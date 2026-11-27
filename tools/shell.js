(function () {
	'use strict';

	// 1. 沙箱安全存储封装：防止 Reddit App / iOS 隐私策略下访问 localStorage 抛 SecurityError 阻断启动
	var _memStorage = {};
	var safeStorageGet = function (key, fallbackVal) {
		try {
			if (window.localStorage) {
				var v = window.localStorage.getItem(key);
				if (v !== null && v !== undefined) return v;
			}
		} catch (_e) {}
		return Object.prototype.hasOwnProperty.call(_memStorage, key) ? _memStorage[key] : fallbackVal;
	};
	var safeStorageSet = function (key, val) {
		_memStorage[key] = String(val);
		try {
			if (window.localStorage) {
				window.localStorage.setItem(key, String(val));
			}
		} catch (_e) {}
	};

	window.innerSelfGetWarmupSeen = function () {
		return safeStorageGet('innerself_warmup_seen_v1', '') === '1';
	};
	window.innerSelfMarkWarmupSeen = function () {
		safeStorageSet('innerself_warmup_seen_v1', '1');
	};

	// 2. 在 Engine 启动之前拦截 AudioContext 构造器：捕获 Godot 4.7 内部闭包上下文用于 iOS 手势解锁
	var _capturedAudioContexts = [];
	var wrapAudioCtor = function (propName) {
		var Orig = window[propName];
		if (typeof Orig !== 'function' || Orig.__innerSelfWrapped) return;
		var Wrapped = function () {
			var args = Array.prototype.slice.call(arguments);
			var inst;
			if (typeof Reflect !== 'undefined' && typeof Reflect.construct === 'function') {
				inst = Reflect.construct(Orig, args, new.target || Orig);
			} else {
				inst = args.length ? new Orig(args[0]) : new Orig();
			}
			try {
				if (inst && _capturedAudioContexts.indexOf(inst) === -1) {
					_capturedAudioContexts.push(inst);
				}
			} catch (_e) {}
			return inst;
		};
		Wrapped.prototype = Orig.prototype;
		try {
			Object.setPrototypeOf(Wrapped, Orig);
		} catch (_e2) {}
		try {
			Object.getOwnPropertyNames(Orig).forEach(function (k) {
				if (k !== 'prototype' && k !== 'length' && k !== 'name' && !Object.prototype.hasOwnProperty.call(Wrapped, k)) {
					try { Wrapped[k] = Orig[k]; } catch (_e3) {}
				}
			});
		} catch (_e4) {}
		Wrapped.__innerSelfWrapped = true;
		try {
			window[propName] = Wrapped;
		} catch (_e5) {}
	};
	wrapAudioCtor('AudioContext');
	wrapAudioCtor('webkitAudioContext');

	var _audioUnlockedOnce = false;
	var unlockCapturedAudio = function () {
		for (var i = 0; i < _capturedAudioContexts.length; i++) {
			var ctx = _capturedAudioContexts[i];
			try {
				if (ctx && ctx.state === 'suspended' && typeof ctx.resume === 'function') {
					ctx.resume().then(function () {
						if (!_audioUnlockedOnce) {
							_audioUnlockedOnce = true;
							if (typeof window.innerSelfGodotAudioUnlocked === 'function') {
								try { window.innerSelfGodotAudioUnlocked(); } catch (_cbErr) {}
							}
						}
					}).catch(function () {});
				} else if (ctx && ctx.state === 'running' && !_audioUnlockedOnce) {
					_audioUnlockedOnce = true;
				}
			} catch (_e) {}
		}
	};
	window.innerSelfGetAudioState = function () {
		return {
			count: _capturedAudioContexts.length,
			states: _capturedAudioContexts.map(function (c) { return c ? c.state : 'unknown'; }),
			unlockedOnce: _audioUnlockedOnce
		};
	};
	['touchstart', 'pointerdown', 'keydown', 'click'].forEach(function (evName) {
		window.addEventListener(evName, unlockCapturedAudio, { capture: true, passive: true });
	});

	var canvas = document.getElementById('canvas');
	// 3. 隔离 Reddit Mobile 竖屏 WebView 下拉刷新与 Feed 滑动冲突（放行明信片预览浮层内的长按与关闭手势）
	var blockFeedScroll = function (e) {
		try {
			if (e.target && e.target.closest && e.target.closest('#innerself-postcard-modal')) return;
		} catch (_e) {}
		if (e.cancelable) e.preventDefault();
	};
	['touchstart', 'touchmove', 'touchend'].forEach(function (evName) {
		if (canvas) canvas.addEventListener(evName, blockFeedScroll, { passive: false });
		document.body.addEventListener(evName, blockFeedScroll, { passive: false });
	});

	// 4. 解析本地浏览器调试参数 (?mode=daily&lang=en&dayId=YYYY-MM-DD)，同时保持 Devvit 无参纯净路由防 404
	window.__DEVVIT_LOCALE__ = window.__DEVVIT_LOCALE__ || '';
	window.__INNERSELF_LANG__ = '';
	window.__INNERSELF_DAY_ID__ = '';
	window.__INNERSELF_MODE__ = '';
	try {
		var sp = new URLSearchParams(window.location.search);
		window.__INNERSELF_LANG__ = sp.get('lang') || '';
		window.__INNERSELF_DAY_ID__ = sp.get('dayId') || '';
		window.__INNERSELF_MODE__ = sp.get('mode') || '';
	} catch (_e) {}

	try {
		/* eslint-disable no-new-func */
		window.__INNERSELF_ALLOW_EVAL__ = (new Function('return true'))() === true;
	} catch (_e2) {
		window.__INNERSELF_ALLOW_EVAL__ = false;
	}

	// 5. Devvit 双向通信桥接 + 早期消息缓冲队列（防止 INIT 在 Godot 就绪前到达被丢弃）
	window.__INNERSELF_BRIDGE_BOUND = true;
	var _pendingHostMessages = [];
	var dispatchToGodot = function (msg) {
		if (!msg || !msg.type) return;
		if (typeof msg.locale === 'string') {
			window.__DEVVIT_LOCALE__ = msg.locale;
		}
		if (typeof msg.dayId === 'string' && msg.dayId.length >= 10) {
			window.__DEVVIT_DAY_ID__ = window.__INNERSELF_DAY_ID__ || msg.dayId;
		}
		if (typeof window.innerSelfGodotMessageHandler === 'function') {
			try {
				window.innerSelfGodotMessageHandler(JSON.stringify(msg));
			} catch (err) {
				console.error('[WebBridge] handler error:', err);
			}
		} else {
			_pendingHostMessages.push(msg);
		}
	};

	window.innerSelfFlushPendingMessages = function () {
		if (typeof window.innerSelfGodotMessageHandler !== 'function') return;
		var copy = _pendingHostMessages.slice();
		_pendingHostMessages.length = 0;
		for (var i = 0; i < copy.length; i++) {
			dispatchToGodot(copy[i]);
		}
	};

	window.addEventListener('message', function (event) {
		var raw = event.data;
		if (!raw) return;
		var msg = raw;
		if (raw.type === 'devvit-message' && raw.data && raw.data.message) {
			msg = raw.data.message;
		} else if (raw.data && raw.data.type && !raw.type) {
			msg = raw.data;
		}
		dispatchToGodot(msg);
	});

	window.innerSelfVibrate = function (pattern) {
		try {
			if (typeof navigator !== 'undefined' && typeof navigator.vibrate === 'function') {
				navigator.vibrate(pattern);
			}
		} catch (_e) {}
	};

	// 无 unsafe-eval 的 1080x1440 拍立得精美日签离屏绘制与触发下载
	window.innerSelfExportPostcard = function (jsonStr) {
		try {
			var rawD = typeof jsonStr === 'string' ? JSON.parse(jsonStr) : (jsonStr || {});
			var d = {
				lang: String(rawD.lang || 'en'),
				date: String(rawD.date || rawD.dayId || new Date().toISOString().slice(0, 10)),
				title: String(rawD.title || rawD.dayLabel || 'Daily Mind Maze'),
				qEn: String(rawD.qEn || rawD.quoteEn || rawD.quote || 'Two selves, one move.'),
				qZh: String(rawD.qZh || rawD.quoteZh || ''),
				steps: Number.isFinite(Number(rawD.steps)) ? Number(rawD.steps) : 0,
				par: Number.isFinite(Number(rawD.par)) ? Number(rawD.par) : 0,
				syncRate: Number.isFinite(Number(rawD.syncRate)) ? Number(rawD.syncRate) : 100,
				beatPct: Number.isFinite(Number(rawD.beatPct)) ? Number(rawD.beatPct) : 90,
				isGold: Boolean(rawD.isGold),
				shotB64: String(rawD.shotB64 || '')
			};
			var W = 1080, H = 1440;
			var cv = document.createElement('canvas');
			cv.width = W; cv.height = H;
			var ctx = cv.getContext('2d');

			var finishAndDownload = function (imgObj) {
				var grad = ctx.createLinearGradient(0, 0, W, H);
				grad.addColorStop(0, '#070b18');
				grad.addColorStop(0.45, '#111a34');
				grad.addColorStop(1, '#1a1130');
				ctx.fillStyle = grad;
				ctx.fillRect(0, 0, W, H);

				var glow1 = ctx.createRadialGradient(280, 320, 20, 280, 320, 440);
				glow1.addColorStop(0, 'rgba(56, 189, 248, 0.22)');
				glow1.addColorStop(1, 'rgba(56, 189, 248, 0)');
				ctx.fillStyle = glow1; ctx.fillRect(0, 0, W, H);

				var glow2 = ctx.createRadialGradient(820, 920, 20, 820, 920, 460);
				glow2.addColorStop(0, 'rgba(167, 139, 250, 0.20)');
				glow2.addColorStop(1, 'rgba(167, 139, 250, 0)');
				ctx.fillStyle = glow2; ctx.fillRect(0, 0, W, H);

				ctx.save();
				for (var i = 0; i < 6500; i++) {
					var nx = ((Math.sin(i * 12.9898) * 43758.5453) % 1 + 1) % 1 * W;
					var ny = ((Math.sin(i * 78.233) * 19341.231) % 1 + 1) % 1 * H;
					ctx.fillStyle = (i % 3 === 0) ? 'rgba(255,255,255,0.032)' : 'rgba(148,163,184,0.018)';
					ctx.fillRect(nx, ny, 2, 2);
				}
				ctx.restore();

				ctx.strokeStyle = 'rgba(253, 224, 71, 0.22)';
				ctx.lineWidth = 2;
				ctx.beginPath(); ctx.roundRect(36, 36, W - 72, H - 72, 26); ctx.stroke();

				ctx.fillStyle = '#fde68a';
				ctx.font = 'bold 24px "Hiragino Sans GB", "PingFang SC", system-ui, sans-serif';
				ctx.fillText('✦  ' + d.date, 80, 96);

				ctx.textAlign = 'right';
				ctx.fillStyle = '#94a3b8';
				ctx.font = '600 22px system-ui, sans-serif';
				ctx.fillText('INNER SELF  ·  MIND POSTCARD', W - 80, 96);
				ctx.textAlign = 'left';

				var cardX = 70, cardY = 136, cardW = 940, cardH = 748;
				ctx.save();
				ctx.shadowColor = 'rgba(0, 0, 0, 0.65)';
				ctx.shadowBlur = 46;
				ctx.shadowOffsetY = 22;
				ctx.fillStyle = '#f8fafc';
				ctx.beginPath(); ctx.roundRect(cardX, cardY, cardW, cardH, 24); ctx.fill();
				ctx.restore();

				var picX = cardX + 28, picY = cardY + 28, picW = cardW - 56, picH = 612;
				ctx.save();
				ctx.beginPath();
				ctx.roundRect(picX, picY, picW, picH, 16);
				ctx.clip();

				if (imgObj) {
					var sc = Math.max(picW / imgObj.width, picH / imgObj.height);
					var dw = imgObj.width * sc, dh = imgObj.height * sc;
					ctx.drawImage(imgObj, picX + (picW - dw) / 2, picY + (picH - dh) / 2, dw, dh);
					var edgeGrad = ctx.createLinearGradient(0, picY + picH - 90, 0, picY + picH);
					edgeGrad.addColorStop(0, 'rgba(7,11,24,0)');
					edgeGrad.addColorStop(1, 'rgba(7,11,24,0.42)');
					ctx.fillStyle = edgeGrad;
					ctx.fillRect(picX, picY + picH - 90, picW, 90);
				} else {
					var art = ctx.createLinearGradient(picX, picY, picX + picW, picY + picH);
					art.addColorStop(0, '#091026'); art.addColorStop(1, '#1a1438');
					ctx.fillStyle = art; ctx.fillRect(picX, picY, picW, picH);
					var cx = picX + picW / 2, cy = picY + picH / 2;
					ctx.strokeStyle = 'rgba(125,211,252,0.75)'; ctx.lineWidth = 4;
					ctx.strokeRect(cx - 110, cy - 110, 220, 220);
					ctx.fillStyle = '#38bdf8'; ctx.beginPath(); ctx.arc(cx - 55, cy, 34, 0, Math.PI * 2); ctx.fill();
					ctx.fillStyle = '#a855f7'; ctx.beginPath(); ctx.arc(cx + 55, cy, 34, 0, Math.PI * 2); ctx.fill();
				}
				ctx.restore();

				ctx.strokeStyle = 'rgba(15, 23, 42, 0.14)';
				ctx.lineWidth = 2;
				ctx.beginPath(); ctx.roundRect(picX, picY, picW, picH, 16); ctx.stroke();

				ctx.fillStyle = '#0f172a';
				ctx.font = 'bold 28px "Hiragino Sans GB", "PingFang SC", system-ui, sans-serif';
				ctx.textAlign = 'center';
				ctx.fillText(d.title, W / 2, cardY + picH + 86);
				ctx.textAlign = 'left';

				ctx.fillStyle = '#f59e0b';
				ctx.fillRect(86, 944, 6, 134);

				var wrapText = function (text, x, y, maxW, lineH) {
					var line = '', curY = y;
					for (var ci = 0; ci < text.length; ci++) {
						var ch = text.charAt(ci);
						var test = line + ch;
						if (ctx.measureText(test).width > maxW && line.length > 0) {
							ctx.fillText(line, x, curY);
							line = ch; curY += lineH;
						} else line = test;
					}
					if (line) ctx.fillText(line, x, curY);
				};

				if (d.lang === 'zh') {
					ctx.fillStyle = '#f8fafc';
					ctx.font = 'bold 31px "Hiragino Sans GB", "PingFang SC", system-ui, sans-serif';
					wrapText(d.qZh, 114, 982, 860, 44);
					ctx.fillStyle = '#94a3b8';
					ctx.font = 'italic 21px Georgia, serif';
					wrapText(d.qEn, 114, 1082, 860, 30);
				} else {
					ctx.fillStyle = '#f8fafc';
					ctx.font = '600 29px Georgia, system-ui, serif';
					wrapText('“' + d.qEn + '”', 114, 984, 860, 42);
					ctx.fillStyle = '#94a3b8';
					ctx.font = '22px "Hiragino Sans GB", system-ui, sans-serif';
					wrapText(d.qZh, 114, 1086, 860, 30);
				}

				ctx.strokeStyle = 'rgba(148, 163, 184, 0.25)';
				ctx.lineWidth = 2;
				ctx.beginPath(); ctx.moveTo(86, 1152); ctx.lineTo(W - 86, 1152); ctx.stroke();

				ctx.fillStyle = '#7dd3fc';
				ctx.font = 'bold 26px system-ui, sans-serif';
				var line1 = d.lang === 'zh'
					? '✦  融合步数: ' + d.steps + ' 步   |   完美 Par: ' + d.par + ' 步'
					: '✦  Moves: ' + d.steps + '   |   Par Target: ' + d.par;
				ctx.fillText(line1, 86, 1212);

				ctx.fillStyle = d.isGold ? '#4ade80' : '#c4b5fd';
				ctx.font = '600 24px system-ui, sans-serif';
				var line2 = d.lang === 'zh'
					? '✦  双生共鸣率: ' + d.syncRate + '%   ·   超越今日 ' + d.beatPct + '% 探索者'
					: '✦  Harmonic Sync: ' + d.syncRate + '%   ·   Beat ' + d.beatPct + '% of Subreddit Players';
				ctx.fillText(line2, 86, 1262);

				ctx.fillStyle = '#64748b';
				ctx.font = '20px system-ui, sans-serif';
				ctx.fillText('Inner Self · 3D Dual-Self Mind Maze · r/InnerSelf', 86, 1344);

				ctx.save();
				ctx.translate(W - 186, 1270);
				ctx.rotate(-0.12);
				ctx.fillStyle = 'rgba(220, 38, 38, 0.14)';
				ctx.strokeStyle = '#ef4444';
				ctx.lineWidth = 5;
				ctx.beginPath(); ctx.roundRect(-64, -56, 128, 112, 14); ctx.fill(); ctx.stroke();
				ctx.lineWidth = 1.5;
				ctx.beginPath(); ctx.roundRect(-55, -47, 110, 94, 10); ctx.stroke();
				ctx.fillStyle = '#fca5a5';
				ctx.textAlign = 'center';
				if (d.lang === 'zh') {
					ctx.font = 'bold 31px "Hiragino Sans GB", serif';
					ctx.fillText('真我', 0, -6);
					ctx.fillText('合一', 0, 34);
				} else {
					ctx.font = 'bold 26px Georgia, serif';
					ctx.fillText('INNER', 0, -6);
					ctx.fillText('SELF', 0, 30);
				}
				ctx.restore();

				var dataUrl = cv.toDataURL('image/png', 1.0);
				var ua = (typeof navigator !== 'undefined' && navigator.userAgent) ? navigator.userAgent : '';
				var isMobileOrIframe = /iPhone|iPad|iPod|Android/i.test(ua) || (window.parent && window.parent !== window);

				if (!isMobileOrIframe) {
					var a = document.createElement('a');
					a.download = 'InnerSelf_Postcard_' + Date.now() + '.png';
					a.href = dataUrl;
					document.body.appendChild(a);
					a.click();
					document.body.removeChild(a);
				} else {
					try {
						var aMob = document.createElement('a');
						aMob.download = 'InnerSelf_Postcard_' + Date.now() + '.png';
						aMob.href = dataUrl;
						document.body.appendChild(aMob);
						aMob.click();
						document.body.removeChild(aMob);
					} catch (_dlErr) {}

					var oldModal = document.getElementById('innerself-postcard-modal');
					if (oldModal && oldModal.parentNode) oldModal.parentNode.removeChild(oldModal);

					var modal = document.createElement('div');
					modal.id = 'innerself-postcard-modal';
					modal.style.cssText = 'position:fixed;inset:0;z-index:99999;background:rgba(5,10,22,0.92);display:flex;flex-direction:column;align-items:center;justify-content:center;padding:max(58px,calc(env(safe-area-inset-top) + 44px)) 16px max(20px,env(safe-area-inset-bottom)) 16px;box-sizing:border-box;gap:12px;';

					var closeBtn = document.createElement('button');
					closeBtn.type = 'button';
					closeBtn.textContent = '✕ Close';
					closeBtn.style.cssText = 'position:fixed;top:max(16px,env(safe-area-inset-top));right:max(16px,env(safe-area-inset-right));z-index:100000;min-height:38px;padding:7px 14px;border-radius:999px;border:1px solid rgba(148,163,184,0.45);background:rgba(15,23,42,0.92);color:#f8fafc;font:700 13px/1.2 -apple-system,BlinkMacSystemFont,sans-serif;cursor:pointer;';
					closeBtn.onclick = function () {
						if (modal.parentNode) modal.parentNode.removeChild(modal);
					};

					var hintTop = document.createElement('div');
					hintTop.textContent = 'Long-press image to Save or Share';
					hintTop.style.cssText = 'color:#fde047;font:700 13px/1.3 -apple-system,BlinkMacSystemFont,sans-serif;text-align:center;letter-spacing:0.3px;';

					var previewImg = document.createElement('img');
					previewImg.src = dataUrl;
					previewImg.alt = 'Inner Self Mind Postcard';
					previewImg.style.cssText = 'max-width:92vw;max-height:74vh;width:auto;height:auto;border-radius:14px;box-shadow:0 18px 44px rgba(0,0,0,0.65);border:1.5px solid rgba(125,211,252,0.42);-webkit-touch-callout:default;user-select:none;pointer-events:auto;';

					modal.onclick = function (ev) {
						if (ev.target === modal && modal.parentNode) modal.parentNode.removeChild(modal);
					};
					modal.appendChild(closeBtn);
					modal.appendChild(hintTop);
					modal.appendChild(previewImg);
					document.body.appendChild(modal);
				}
			};

			if (d.snapB64 && d.snapB64.length > 0) {
				var im = new Image();
				im.onload = function () { finishAndDownload(im); };
				im.onerror = function () { finishAndDownload(null); };
				im.src = 'data:image/png;base64,' + d.snapB64;
			} else {
				finishAndDownload(null);
			}
		} catch (err) {
			console.warn('[Postcard] export error:', err);
		}
	};

	window.innerSelfPostToHost = function (jsonStr) {
		try {
			var payload = typeof jsonStr === 'string' ? JSON.parse(jsonStr) : jsonStr;
			if (window.parent && window.parent !== window) {
				window.parent.postMessage(payload, '*');
				window.parent.postMessage({ type: 'webViewMessage', data: payload }, '*');
			}
			if (window.InnerSelfBridge && typeof window.InnerSelfBridge.onGameMessage === 'function') {
				window.InnerSelfBridge.onGameMessage(payload);
			}

			// Devvit Web 0.15.x 同源 /api/* 服务端对接（仅在真实 Devvit/Reddit WebView 宿主下启用，本地预览跳过防 404）
			var hostName = (window.location && window.location.hostname) ? window.location.hostname.toLowerCase() : '';
			var isLocalHost = (hostName === 'localhost' || hostName === '127.0.0.1' || hostName === '::1' || hostName === '');
			var isDevvitWebHost = !isLocalHost && !!(
				document.querySelector('script[src*="devvit"]') ||
				hostName.indexOf('devvit') !== -1 ||
				hostName.indexOf('reddit') !== -1 ||
				hostName.indexOf('redd.it') !== -1 ||
				(window.parent && window.parent !== window)
			);
			if (isDevvitWebHost && payload && payload.type) {
				var endpoint = '';
				if (payload.type === 'READY' || payload.type === 'REQUEST_DAILY_STATS') {
					endpoint = '/api/init';
				} else if (payload.type === 'SUBMIT_DAILY_RUN') {
					endpoint = '/api/submit-run';
				} else if (payload.type === 'POST_COMMENT') {
					endpoint = '/api/post-comment';
				} else if (payload.type === 'SUBMIT_UGC_CODE') {
					endpoint = '/api/submit-ugc';
				} else if (payload.type === 'UGC_ATTEMPT') {
					endpoint = '/api/ugc-attempt';
				} else if (payload.type === 'ACHIEVEMENT_UNLOCKED') {
					endpoint = '/api/achievement';
				}
				if (endpoint) {
					fetch(endpoint, {
						method: 'POST',
						headers: { 'Content-Type': 'application/json' },
						body: JSON.stringify(payload),
						credentials: 'same-origin'
					}).then(function (rsp) {
						return rsp.json();
					}).then(function (reply) {
						if (reply && reply.type) {
							dispatchToGodot(reply);
						}
					}).catch(function (_err) {
						if (payload.type === 'POST_COMMENT') {
							dispatchToGodot({
								type: 'COMMENT_POSTED',
								ok: false,
								errorCode: 'NETWORK_ERROR',
								message: 'Could not reach Reddit server — grid copied to clipboard.'
							});
						}
					});
				}
			}
		} catch (err) {
			console.warn('[WebBridge] postMessage err:', err);
		}
	};

	var statusEl = document.getElementById('status');
	var progInner = document.getElementById('status-progress-inner');
	var subEl = document.getElementById('status-sub');
	var pctEl = document.getElementById('status-pct');
	var noticeEl = document.getElementById('status-notice');
	var cfgEl = document.getElementById('godot-config');
	var config = JSON.parse(cfgEl ? cfgEl.textContent : '{}');
	config.ensureCrossOriginIsolationHeaders = false;

	var _bootT0 = (typeof performance !== 'undefined' && performance.now) ? performance.now() : Date.now();
	var _dlDoneAt = 0;
	var _engineReadyAt = 0;
	var _firstFrameLogged = false;
	var _compilingShown = false;
	var nowMs = function () {
		return (typeof performance !== 'undefined' && performance.now) ? performance.now() : Date.now();
	};
	var enterCompilingStage = function () {
		if (_compilingShown || _firstFrameLogged) return;
		_compilingShown = true;
		if (!_dlDoneAt) _dlDoneAt = nowMs();
		if (progInner) {
			progInner.style.width = '100%';
			progInner.classList.add('compiling');
		}
		if (pctEl) pctEl.textContent = '100%';
		if (subEl) subEl.textContent = 'Compiling 3D Shaders... Almost ready!';
		window.__INNERSELF_COMPILING_STATE__ = {
			shown: true,
			pct: '100%',
			label: 'Compiling 3D Shaders... Almost ready!',
			atMs: Math.max(0, Math.round(_dlDoneAt - _bootT0))
		};
	};
	window.__INNERSELF_BOOT_METRICS__ = {
		t1DownloadMs: null,
		t2InstantiateMs: null,
		t3FirstFrameMs: null,
		totalMs: null
	};
	window.innerSelfMarkFirstFrame = function () {
		if (_firstFrameLogged) return;
		_firstFrameLogged = true;
		if (progInner) progInner.classList.remove('compiling');
		if (statusEl) statusEl.style.display = 'none';
		var tNow = nowMs();
		var dlAt = _dlDoneAt || _engineReadyAt || tNow;
		var instAt = _engineReadyAt || tNow;
		var m = {
			t1DownloadMs: Math.max(0, Math.round(dlAt - _bootT0)),
			t2InstantiateMs: Math.max(0, Math.round(instAt - dlAt)),
			t3FirstFrameMs: Math.max(0, Math.round(tNow - instAt)),
			totalMs: Math.max(0, Math.round(tNow - _bootT0))
		};
		window.__INNERSELF_BOOT_METRICS__ = m;
		try {
			if (canvas && canvas.dataset) {
				canvas.dataset.bootMetrics = JSON.stringify(m);
			}
		} catch (_bmErr) {}
		console.info(
			'[BootMetrics] T1 Download=' + m.t1DownloadMs + 'ms | T2 Instantiate=' + m.t2InstantiateMs + 'ms | T3 FirstFrame=' + m.t3FirstFrameMs + 'ms | Total=' + m.totalMs + 'ms'
		);
	};

	var engine = new Engine(config);
	engine.startGame({
		canvas: canvas,
		onProgress: function (current, total) {
			if (total > 0 && progInner) {
				var rawPct = Math.round((current / total) * 100);
				if (current >= total || rawPct >= 99) {
					enterCompilingStage();
					return;
				}
				var pct = Math.min(99, Math.max(0, rawPct));
				progInner.style.width = pct + '%';
				if (pctEl) pctEl.textContent = pct + '%';
				if (subEl) {
					if (pct < 45) subEl.textContent = 'Downloading 3D Engine...';
					else subEl.textContent = 'Building Today\'s Cube...';
				}
			}
		}
	}).then(function () {
		_engineReadyAt = nowMs();
		enterCompilingStage();
		setTimeout(function () {
			if (!_firstFrameLogged && window.innerSelfMarkFirstFrame) {
				window.innerSelfMarkFirstFrame();
			}
		}, 1500);
	}).catch(function (err) {
		if (noticeEl) {
			noticeEl.style.display = 'block';
			noticeEl.textContent = String(err && err.message ? err.message : err);
		}
	});
})();
