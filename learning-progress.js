// Indicadores de aprendizagem: eventos idempotentes e tempo real de reprodução.
class LearningProgress {
  constructor(client, userId, initial, onChange, onError) {
    this.client = client;
    this.userId = userId;
    this.state = initial || { watched_seconds: 0, completed: {} };
    this.onChange = onChange;
    this.onError = onError;
    this.prefix = `villelatech-learning-event:${userId}:`;
    this.pending = new Map();
    this.saving = null;
    this.stopped = false;
    try {
      for (let index = 0; index < localStorage.length; index += 1) {
        const key = localStorage.key(index);
        if (key.startsWith(this.prefix)) {
          const event = JSON.parse(localStorage.getItem(key));
          this.pending.set(event.id, event);
        }
      }
    } catch (error) {
      this.onError(error);
    }
    this.timer = setInterval(() => void this.sync(), 10000);
    this.notify();
    void this.sync();
  }

  notify() {
    const completed = { ...this.state.completed };
    let seconds = Number(this.state.watched_seconds) || 0;
    this.pending.forEach((event) => {
      seconds += event.seconds;
      if (event.content && !event.video) completed[event.content] = true;
    });
    this.onChange({ seconds, completed });
  }

  record(seconds, content = null, video = null) {
    if (this.stopped || (!seconds && !content && !video)) return;
    if (content && this.state.completed?.[content]) {
      content = null;
      video = null;
    }
    if (content && !video && [...this.pending.values()].some((event) => event.content === content && !event.video)) content = null;
    if (!seconds && !content && !video) return;
    let bytes;
    try {
      bytes = crypto.getRandomValues(new Uint8Array(16));
    } catch (error) {
      this.onError(error);
      return;
    }
    bytes[6] = (bytes[6] & 15) | 64;
    bytes[8] = (bytes[8] & 63) | 128;
    const hex = [...bytes].map((byte) => byte.toString(16).padStart(2, "0")).join("");
    const event = { id: `${hex.slice(0, 8)}-${hex.slice(8, 12)}-${hex.slice(12, 16)}-${hex.slice(16, 20)}-${hex.slice(20)}`, seconds, content, video };
    this.pending.set(event.id, event);
    try {
      localStorage.setItem(this.prefix + event.id, JSON.stringify(event));
    } catch (error) {
      this.onError(error);
    }
    this.notify();
    void this.sync();
  }

  sync() {
    if (this.saving) return this.saving;
    if (this.stopped) return Promise.resolve(false);
    this.saving = Promise.resolve().then(async () => {
      try {
        for (const event of this.pending.values()) {
          if (this.stopped) return false;
          const { data, error } = await this.client.rpc("record_learning_progress", {
            event_id: event.id, seconds_watched: event.seconds, content_key: event.content,
            video_key: event.video?.key || null, video_start: event.video?.start ?? null,
            video_end: event.video?.end ?? null, video_duration: event.video?.duration ?? null,
            video_finished: event.video?.finished || false,
          });
          if (error) throw error;
          const saved = Array.isArray(data) && data.length === 1 ? data[0] : data;
          if (!saved || !Number.isFinite(saved.watched_seconds)
            || !saved.completed || typeof saved.completed !== "object" || Array.isArray(saved.completed)) {
            throw new Error("O servidor retornou dados de aprendizagem inválidos.");
          }
          this.state = saved;
          this.pending.delete(event.id);
          try {
            localStorage.removeItem(this.prefix + event.id);
          } catch (error) {
            this.onError(error);
          }
          if (!this.stopped) this.notify();
        }
        return true;
      } catch (error) {
        this.onError(error);
        return false;
      } finally {
        this.saving = null;
      }
    });
    return this.saving;
  }

  stop() {
    this.stopped = true;
    clearInterval(this.timer);
  }
}

function createWatchTracker(onSeconds, onComplete, clock = () => performance.now()) {
  let playing = false;
  let lastTime = null;
  let lastClock = 0;
  let pending = 0;
  let ranges = [];
  let closed = false;
  function sample(time, rate = 1) {
    if (closed) return;
    const now = clock();
    if (playing && Number.isFinite(time) && lastTime !== null) {
      const elapsed = (now - lastClock) / 1000;
      const advanced = time - lastTime;
      if (elapsed > 0 && elapsed <= 30 && Number.isFinite(rate) && rate > 0
        && advanced > 0 && advanced <= elapsed * rate + 0.6) {
        pending += Math.min(elapsed, advanced / rate);
        const previous = ranges[ranges.length - 1];
        if (previous && lastTime <= previous[1] && time >= previous[0]) {
          previous[0] = Math.min(previous[0], lastTime);
          previous[1] = Math.max(previous[1], time);
        } else {
          ranges.push([lastTime, time]);
        }
      }
    }
    lastTime = Number.isFinite(time) ? time : null;
    lastClock = now;
    if (pending >= 10) flush();
  }
  function flush() {
    if (pending > 0) onSeconds(pending, ranges);
    pending = 0;
    ranges = [];
  }
  return {
    start(time) { if (!closed) { playing = true; lastTime = null; sample(time); } },
    sample,
    seek(time) { if (!closed) { lastTime = null; sample(time); } },
    stop(time, rate) { if (!closed) { sample(time, rate); playing = false; lastTime = null; flush(); } },
    end(time, rate, duration) { if (!closed) { this.stop(time, rate); onComplete(duration); } },
    flush,
    close() { flush(); closed = true; },
  };
}

const learningPlayerScripts = {};
function loadLearningPlayerScript(provider) {
  if (learningPlayerScripts[provider]) return learningPlayerScripts[provider];
  learningPlayerScripts[provider] = new Promise((resolve, reject) => {
    if (provider === "youtube" && window.YT?.Player) return resolve();
    if (provider === "vimeo" && window.Vimeo?.Player) return resolve();
    const script = document.createElement("script");
    const timeout = setTimeout(() => reject(new Error("Tempo esgotado ao carregar o player.")), 15000);
    script.onerror = () => { clearTimeout(timeout); reject(new Error("Não foi possível carregar o player.")); };
    if (provider === "youtube") {
      const previous = window.onYouTubeIframeAPIReady;
      window.onYouTubeIframeAPIReady = () => {
        clearTimeout(timeout);
        if (typeof previous === "function") previous();
        resolve();
      };
      script.src = "https://www.youtube.com/iframe_api";
    } else {
      script.src = "https://player.vimeo.com/api/player.js";
      script.onload = () => { clearTimeout(timeout); resolve(); };
    }
    document.head.append(script);
  }).catch((error) => {
    delete learningPlayerScripts[provider];
    throw error;
  });
  return learningPlayerScripts[provider];
}

function trackEmbeddedVideo(frame, provider, tracker, onError) {
  let disposed = false;
  let player;
  let interval;
  let readyTimeout;
  const reportError = (error) => { if (!disposed) onError(error); };
  void loadLearningPlayerScript(provider).then(() => {
    if (disposed) return;
    readyTimeout = setTimeout(() => reportError(new Error("O player não respondeu ao iniciar.")), 15000);
    if (provider === "youtube") {
      player = new window.YT.Player(frame, {
        events: {
          onReady: () => clearTimeout(readyTimeout),
          onStateChange(event) {
            if (disposed) return;
            const time = player.getCurrentTime();
            const rate = player.getPlaybackRate();
            if (event.data === 1) tracker.start(time);
            else if (event.data === 0) tracker.end(time, rate, player.getDuration());
            else tracker.stop(time, rate);
          },
          onError: () => { clearTimeout(readyTimeout); reportError(new Error("O YouTube não conseguiu reproduzir o vídeo.")); },
        },
      });
      interval = setInterval(() => {
        if (player?.getPlayerState?.() === 1) tracker.sample(player.getCurrentTime(), player.getPlaybackRate());
      }, 1000);
    } else {
      player = new window.Vimeo.Player(frame);
      let playbackRate = 1;
      let playing = false;
      const listen = (event, callback) => player.on(event, (data) => { if (!disposed) callback(data); });
      listen("playbackratechange", (event) => { playbackRate = event.playbackRate; });
      listen("play", (event) => { playing = true; tracker.start(event.seconds); });
      listen("timeupdate", (event) => tracker.sample(event.seconds, playbackRate));
      listen("seeking", (event) => tracker.seek(event.seconds));
      listen("pause", (event) => { playing = false; tracker.stop(event.seconds, playbackRate); });
      listen("bufferstart", (event) => tracker.stop(event.seconds, playbackRate));
      listen("bufferend", (event) => { if (playing) tracker.start(event.seconds); });
      listen("ended", (event) => { playing = false; tracker.end(event.seconds, playbackRate, event.duration); });
      listen("error", reportError);
      void player.ready().then(() => clearTimeout(readyTimeout), (error) => {
        clearTimeout(readyTimeout);
        reportError(error);
      });
    }
  }).catch(reportError);
  return () => {
    disposed = true;
    clearInterval(interval);
    clearTimeout(readyTimeout);
    tracker.flush();
    if (provider === "youtube" && player?.stopVideo) player.stopVideo();
    if (provider === "vimeo" && player) void player.unload().catch((error) => console.error("Não foi possível parar o vídeo do Vimeo.", error));
  };
}
