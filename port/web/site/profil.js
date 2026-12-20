// Page Profil : /profil (la cuenta conectada) y /user/<id Eternaltwin> (la de cualquiera, publica), como un perfil de Twinoid: a la
// izquierda la ficha del jugador y las planetas que tiene hoy, a la derecha el modulo Statistiques de Twinoid (total de puntos, los tres
// contadores mas altos, pestanas Statistiques y Gains, lista "x N"). Datos: GET /api/profile/<id>. Las contribuciones (bloques,
// planetas, ideas) son estadisticas como las demas, sin nota. Un operador (staff en la respuesta) ve ademas las anomalias por tipo y
// el panel de las contribuciones (POST y DELETE /api/profile/<id>/manual, que el servidor niega a los demas). Nunca un 0.
(function() {
	"use strict";
	if( document.documentElement.className.split(" ").indexOf("on-profil") < 0 ) return;
	var G = window.G55;
	var t = G.t;
	var root = document.getElementById("profil");
	var KINDS = ["block", "planet", "idea", "bug"];
	// las cifras doradas de Twinoid (img/twinoid/fontBitmap.png, linea de 10 px): x y ancho de cada cifra
	var DIGIT_X = [1, 8, 13, 20, 27, 34, 41, 48, 55, 62];
	// view: loading, login, unknown, error o profile; tab: stats o wins; open: las estadisticas con sus titulos desplegados
	var st = { view: "loading", id: null, self: false, session: null, data: null, tab: "stats", open: {}, help: false, busy: false,
		msg: null, copied: 0, keep: null };

	function el( tag, cls, text ) {
		var e = document.createElement(tag);
		if( cls ) e.className = cls;
		if( text != null ) e.textContent = text;
		return e;
	}

	/** un texto de la API ({fr, en, es}) en la lengua de la pagina */
	function tr( o ) {
		if( o == null ) return "";
		if( typeof o == "string" ) return o;
		var l = G.lang();
		if( o[l] ) return o[l];
		if( o.en ) return o.en;
		for( var k in o ) if( o[k] ) return String(o[k]);
		return "";
	}

	function num( n ) { try { return new Intl.NumberFormat(G.lang()).format(n); } catch( e ) { return String(n); } }
	function day( ms ) {
		try { return new Intl.DateTimeFormat(G.lang(), { day: "numeric", month: "long", year: "numeric" }).format(new Date(ms)); }
		catch( e ) { return new Date(ms).toLocaleDateString(); }
	}
	function stamp( ms ) {
		try { return new Intl.DateTimeFormat(G.lang(), { dateStyle: "medium", timeStyle: "short" }).format(new Date(ms)); }
		catch( e ) { return new Date(ms).toLocaleString(); }
	}
	/** la ultima conexion: "il y a 3 heures" la ultima semana, la fecha despues */
	function ago( ms ) {
		var s = (Date.now() - ms) / 1000;
		if( !(s >= 0 && s < 7 * 86400) || !window.Intl || !Intl.RelativeTimeFormat ) return stamp(ms);
		var rt = new Intl.RelativeTimeFormat(G.lang(), { numeric: "auto" });
		if( s < 3600 ) return rt.format(-Math.max(1, Math.round(s / 60)), "minute");
		if( s < 86400 ) return rt.format(-Math.round(s / 3600), "hour");
		return rt.format(-Math.round(s / 86400), "day");
	}

	/** una imagen; si no se puede cargar, la de repuesto o una estrella dorada */
	function icon( src, spare, cls ) {
		cls = "profIco" + (cls ? " " + cls : "");
		if( !src && !spare ) return el("span", cls + " none");
		var img = el("img", cls);
		img.alt = "";
		img.onerror = function() {
			if( spare && img.getAttribute("src") != spare ) img.src = spare;
			else if( img.parentNode ) img.parentNode.replaceChild(el("span", cls + " none"), img);
		};
		img.src = src || spare;
		return img;
	}

	function planetIcon( biome ) {
		var ok = typeof biome == "string" && /^[a-z0-9]+$/.test(biome);
		return icon("/site/img/planets/" + (ok ? biome : "unknown") + ".png", "/site/img/planets/unknown.png");
	}

	/** un numero con las cifras doradas de Twinoid (el texto queda para los lectores de pantalla) */
	function bitmapNumber( n ) {
		var box = el("span", "tid_digits");
		box.setAttribute("aria-label", String(n));
		var s = String(Math.max(0, Math.floor(n)));
		for( var i = 0; i < s.length; i++ ) {
			var d = s.charCodeAt(i) - 48;
			var c = el("span", "tid_bitmapFont");
			c.style.width = (d == 1 ? 5 : 7) + "px";
			c.style.backgroundPosition = -DIGIT_X[d] + "px -8px";
			box.appendChild(c);
		}
		return box;
	}

	function portal() {
		var s = st.session;
		return s && typeof s.portal == "string" && /^https?:\/\//.test(s.portal) ? s.portal.replace(/\/+$/, "") : "https://eternaltwin.org";
	}

	/** una caja del sitio (cargando, conexion, errores) */
	function box( title ) {
		var b = el("div", "sbox");
		b.appendChild(el("h2", null, title));
		return b;
	}

	/** un panel con el marco de la ficha de Twinoid: titulo (y cifra) arriba; lo de dentro va en .body */
	function panel( title, count ) {
		var p = el("div", "tid_userSheet tid_panel");
		var bg = p.appendChild(el("div", "tid_userSheetBg")).appendChild(el("div", "tid_bgRight"));
		var h = bg.appendChild(el("div", "tid_header")).appendChild(el("div", "tid_headerRight")).appendChild(el("h2", "tid_userName", title));
		if( count ) h.appendChild(el("span", "tid_count", num(count)));
		p.body = bg.appendChild(el("div", "tid_body"));
		p.appendChild(el("div", "tid_footer")).appendChild(el("div", "tid_footerRight"));
		return p;
	}

	// ---- los datos que se ensenan

	/** todas las estadisticas (> 0), de la mas alta a la mas baja, con los titulos ganados de cada una */
	function statList( d ) {
		var list = [], byKey = {};
		for( var i = 0; i < d.groups.length; i++ ) {
			var ss = d.groups[i].stats || [];
			for( var j = 0; j < ss.length; j++ ) {
				var s = ss[j];
				if( typeof s.value != "number" || !(s.value > 0) || byKey[s.key] ) continue;
				byKey[s.key] = { key: s.key, name: tr(s.name), desc: tr(s.desc), icon: s.icon, value: s.value, wins: [] };
				list.push(byKey[s.key]);
			}
		}
		for( var k = 0; k < d.goals.length; k++ ) if( byKey[d.goals[k].stat] ) byKey[d.goals[k].stat].wins.push(d.goals[k]);
		list.sort(function( a, b ) { return b.value - a.value; });
		return { list: list, byKey: byKey };
	}

	/**
	 * lo que da un palier: su titulo entre comillas con su icono, o solo su icono (un picto, title null). El titulo en masculino
	 * (title; titleF, el femenino, no se usa: no se sabe a quien se lee)
	 */
	function reward( g ) {
		var box = el("span", "tid_reward");
		box.appendChild(icon(g.icon, null, "small"));
		var name = tr(g.title);
		if( name ) box.appendChild(document.createTextNode(" \u00ab\u00a0" + name + "\u00a0\u00bb"));
		return box;
	}

	/** el titulo como se lleva: delante del nombre (prefix), detras (suffix) o solo */
	function worn( g, name ) {
		var title = tr(g.title);
		return g.form == "prefix" ? title + " " + name : g.form == "suffix" ? name + " " + title : title;
	}

	/** el total de puntos: el del servidor, o la suma de los de cada titulo; null si no se sabe */
	function points( d ) {
		if( typeof d.points == "number" ) return d.points;
		var sum = 0, any = false;
		for( var i = 0; i < d.goals.length; i++ ) if( typeof d.goals[i].points == "number" ) { sum += d.goals[i].points; any = true; }
		return any ? sum : null;
	}

	// ---- copiar el enlace publico (/user/<id>)

	function copyLink() {
		var url = location.origin + "/user/" + encodeURIComponent(st.id);
		function done() {
			st.copied = Date.now();
			render();
			setTimeout(function() { if( Date.now() - st.copied >= 1900 ) { st.copied = 0; render(); } }, 2000);
		}
		function manual() {
			var f = el("textarea");
			f.value = url;
			f.setAttribute("readonly", "");
			f.style.position = "fixed";
			f.style.opacity = "0";
			document.body.appendChild(f);
			f.select();
			var ok = false;
			try { ok = document.execCommand("copy"); } catch( e ) {}
			document.body.removeChild(f);
			if( ok ) done(); else window.prompt(t("profile.copy"), url);
		}
		if( navigator.clipboard && navigator.clipboard.writeText ) navigator.clipboard.writeText(url).then(done, manual);
		else manual();
	}

	// ---- la ficha del jugador (la de Twinoid: cabecera con el nombre y el titulo, avatar, detalles, botones)

	function sheet( d ) {
		var card = el("div", "tid_userSheet");
		var bg = card.appendChild(el("div", "tid_userSheetBg")).appendChild(el("div", "tid_bgRight"));
		var head = bg.appendChild(el("div", "tid_header")).appendChild(el("div", "tid_headerRight"));
		head.appendChild(el("h2", "tid_userName", d.user.name));
		// el titulo: el ultimo ganado (los paliers sin titulo solo dan un picto)
		var last = null;
		for( var i = 0; i < d.goals.length && !last; i++ ) if( tr(d.goals[i].title) ) last = d.goals[i];
		if( last ) {
			var ti = head.appendChild(el("div", "tid_title"));
			ti.appendChild(icon(last.icon, null, "small"));
			ti.appendChild(document.createTextNode(" " + worn(last, d.user.name)));
		}
		var body = bg.appendChild(el("div", "tid_body"));
		// el avatar por defecto de Twinoid: la inicial sobre un color sacado del id
		var av = body.appendChild(el("div", "tid_twinoidAvatar tid_default"));
		var h = 0, id = String(d.user.id);
		for( var k = 0; k < id.length; k++ ) h = (h * 31 + id.charCodeAt(k)) % 1000;
		av.classList.add("tid_color" + h % 10);
		av.appendChild(el("span", null, (d.user.name || "?").charAt(0)));
		var det = body.appendChild(el("div", "tid_details"));
		var asv = det.appendChild(el("div", "tid_asv"));
		if( d.online ) asv.appendChild(el("div", "tid_age tid_online", t("profile.online")));
		else if( d.last ) asv.appendChild(el("div", "tid_age", t("profile.last").replace("{d}", ago(d.last))));
		if( d.since ) asv.appendChild(el("div", "tid_city", t("profile.since").replace("{d}", day(d.since))));
		var bar = det.appendChild(el("div", "tid_buttonBar"));
		var a = bar.appendChild(el("a", null, t("profile.etwin")));
		a.href = portal() + "/users/" + encodeURIComponent(d.user.id);
		a.target = "_blank";
		a.rel = "noopener";
		if( st.self ) {
			var c = bar.appendChild(el("a", null, t(st.copied ? "profile.copied" : "profile.copy")));
			c.href = "/user/" + encodeURIComponent(st.id);
			c.setAttribute("data-focus", "copy");
			c.onclick = function( e ) { e.preventDefault(); copyLink(); };
		}
		card.appendChild(el("div", "tid_footer")).appendChild(el("div", "tid_footerRight"));
		return card;
	}

	// ---- el modulo Statistiques de Twinoid (sus clases tid_*, sus tres colores: los de Galaxy55, site.css)

	function goalsModule( d ) {
		var sl = statList(d), stats = sl.list;
		var mod = el("div", "tid_userGoals");
		var inner = mod.appendChild(el("div", "tid_userGoals_bg tid_bg2")).appendChild(el("div", "tid_userGoals_bgRight"));
		inner.appendChild(el("div", "tid_crownWrapper")).appendChild(el("div", "tid_crown"));
		inner.appendChild(el("div", "tid_userGoals_headerLeft tid_bg1")).appendChild(el("h2", "tid_bgRight", t("profile.stats.title")));
		inner.appendChild(el("div", "tid_userGoals_headerBorder"));
		var goals = inner.appendChild(el("div", "tid_goals"));
		var pts = points(d);
		if( pts != null ) {
			// 1 point, 0,5 point en frances; 0.5 points en ingles: las reglas de plural de cada idioma
			var one = false;
			try { one = new Intl.PluralRules(G.lang()).select(pts) == "one"; } catch( e ) {}
			goals.appendChild(el("div", "tid_overall", t(one ? "profile.points.one" : "profile.points").replace("{n}", num(pts))));
		}
		if( !stats.length ) {
			goals.appendChild(el("div", "tid_empty", t("profile.stats.none")));
		} else {
			// les trois compteurs les plus hauts
			var top = goals.appendChild(el("div", "tid_top"));
			for( var i = 0; i < Math.min(3, stats.length); i++ ) {
				var s = stats[i], won = s.wins.length > 0;
				var g = top.appendChild(el("div", "tid_goal tid_bg3" + (won ? " tid_rare" : "")));
				g.title = s.desc || s.name;
				g.appendChild(el("div", "tid_countWrapper")).appendChild(el("div", "tid_count tid_bg3")).appendChild(bitmapNumber(s.value));
				var cell = g.appendChild(el("div", "tid_cell"));
				cell.appendChild(el("div", "tid_icon")).appendChild(icon(s.icon));
				cell.appendChild(el("div", "tid_name" + (won ? " tid_gold" : ""), s.name));
			}
			var tabs = goals.appendChild(el("div", "tid_tabs"));
			tabs.appendChild(tabButton("stats", t("profile.stats")));
			tabs.appendChild(tabButton("wins", t("profile.wins")));
			goals.appendChild(st.tab == "wins" ? winsBlock(d, sl.byKey) : statsBlock(stats));
		}
		// que signifient ces compteurs : una burbuja en Twinoid, aqui un texto que se abre (tambien en el movil)
		var help = inner.appendChild(el("div", "tid_goalHelp"));
		var q = help.appendChild(el("button", "tid_help", t("profile.help.q")));
		q.type = "button";
		q.setAttribute("aria-expanded", st.help ? "true" : "false");
		q.setAttribute("data-focus", "help");
		q.onclick = function() { st.help = !st.help; render(); };
		if( st.help ) help.appendChild(el("p", "tid_helpText", t("profile.help.a")));
		mod.appendChild(el("div", "tid_userGoals_footerLeft tid_bg2")).appendChild(el("div", "tid_bgRight"));
		return mod;
	}

	function tabButton( id, label ) {
		var on = st.tab == id;
		var b = el("button", "tid_" + id + (on ? " tid_active tid_bg3" : ""), label);
		b.type = "button";
		b.setAttribute("aria-pressed", on ? "true" : "false");
		b.setAttribute("data-focus", "tab-" + id);
		b.onclick = function() { st.tab = id; render(); };
		return b;
	}

	/** Statistiques: icono, nombre (dorado con un titulo ganado), "x N"; un clic despliega los titulos ganados */
	function statsBlock( stats ) {
		var wrap = el("div", "tid_goalListWrapper tid_bg3");
		var table = wrap.appendChild(el("table"));
		for( var i = 0; i < stats.length; i++ ) {
			var s = stats[i], won = s.wins.length > 0;
			var row = table.appendChild(el("tr", won ? "tid_withSubs" : null));
			if( s.desc ) row.title = s.desc;
			row.appendChild(el("td", "tid_icon")).appendChild(icon(s.icon));
			row.appendChild(el("td")).appendChild(el("div", "tid_name" + (won ? " tid_gold" : ""), s.name));
			var score = row.appendChild(el("td", "tid_score"));
			score.appendChild(el("em", null, "x"));
			score.appendChild(document.createTextNode(num(s.value)));
			if( !won ) continue;
			row.tabIndex = 0;
			row.setAttribute("data-focus", "stat-" + s.key);
			row.setAttribute("aria-expanded", st.open[s.key] ? "true" : "false");
			row.onclick = row.onkeydown = (function( key ) {
				return function( e ) {
					if( e.type == "keydown" && e.key != "Enter" && e.key != " " ) return;
					e.preventDefault();
					st.open[key] = !st.open[key];
					render();
				};
			})(s.key);
			if( !st.open[s.key] ) continue;
			for( var j = 0; j < s.wins.length; j++ ) {
				var sub = table.appendChild(el("tr", "tid_reached"));
				sub.appendChild(el("td"));
				sub.appendChild(el("td")).appendChild(reward(s.wins[j]));
				sub.appendChild(el("td", "tid_minor", s.wins[j].at == null ? "" : day(s.wins[j].at)));
			}
		}
		return wrap;
	}

	/** Gains: los titulos ganados, agrupados por estadistica, con sus puntos ("+N") si el servidor los da */
	function winsBlock( d, byKey ) {
		var wrap = el("div", "tid_reachList tid_bg3");
		wrap.appendChild(el("div", "tid_blockTitle", t("profile.wins.title")));
		if( !d.goals.length ) {
			wrap.appendChild(el("div", "tid_empty", t("profile.wins.none")));
			return wrap;
		}
		var order = [], groups = {};
		for( var i = 0; i < d.goals.length; i++ ) {
			var g = d.goals[i];
			if( !groups[g.stat] ) { groups[g.stat] = []; order.push(g.stat); }
			groups[g.stat].push(g);
		}
		var table = wrap.appendChild(el("table"));
		for( var k = 0; k < order.length; k++ ) {
			var s = byKey[order[k]], list = groups[order[k]];
			var head = table.appendChild(el("tr", "tid_reachStat"));
			var name = head.appendChild(el("td", "tid_name"));
			name.colSpan = 2;
			name.appendChild(icon(s ? s.icon : list[0].icon));
			name.appendChild(document.createTextNode(" " + (s ? s.name : order[k])));
			for( var j = 0; j < list.length; j++ ) {
				var w = list[j];
				var row = table.appendChild(el("tr", "tid_reach"));
				if( tr(w.description) ) row.title = tr(w.description);
				var cell = row.appendChild(el("td", "tid_name"));
				cell.appendChild(reward(w));
				cell.appendChild(el("span", "tid_minor", " " + (w.at == null ? t("profile.longago") : day(w.at))));
				row.appendChild(el("td", "tid_value", typeof w.points == "number" ? "+" + num(w.points) : ""));
			}
		}
		return wrap;
	}

	// ---- las planetas que tiene hoy

	function planets( d ) {
		var list = d.planets;
		var b = panel(t("profile.planets"), list.length);
		if( !list.length ) {
			b.body.appendChild(el("div", "tid_empty", t("profile.planets.none")));
			return b;
		}
		var grid = b.body.appendChild(el("ul", "tid_planets"));
		for( var i = 0; i < list.length; i++ ) {
			var p = list[i];
			var li = grid.appendChild(el("li"));
			li.appendChild(planetIcon(p.biome));
			var txt = li.appendChild(el("div", "txt"));
			txt.appendChild(el("div", "name", p.name));
			var type = tr(p.type);
			if( type ) txt.appendChild(el("div", "sub", type));
			txt.appendChild(el("div", p.at == null ? "date far" : "date", p.at == null ? t("profile.longago") : t("profile.held").replace("{d}", day(p.at))));
		}
		return b;
	}

	// ---- lo de los operadores

	/** el panel de las contribuciones: cuantas de cada tipo, +1 y -1 (quita la ultima de ese tipo) */
	function staffPanel( d ) {
		var b = panel(t("profile.manual"));
		b.querySelector("h2").appendChild(el("span", "tid_staff", t("profile.staff")));
		var ul = b.body.appendChild(el("ul", "tid_manual"));
		for( var i = 0; i < KINDS.length; i++ ) {
			var k = KINDS[i];
			var mine = d.manual.filter(function( m ) { return m.kind == k; });
			var li = ul.appendChild(el("li"));
			li.appendChild(el("span", "name", t("profile.kind." + k)));
			li.appendChild(el("span", "val", mine.length ? num(mine.length) : ""));
			var bar = li.appendChild(el("span", "tid_buttonBar"));
			var minus = bar.appendChild(el("button", null, "\u22121"));
			minus.type = "button";
			minus.title = t("profile.remove");
			minus.disabled = st.busy || !mine.length;
			minus.setAttribute("data-focus", "del-" + k);
			minus.onclick = (function( list ) {
				return function() {
					var lastN = list.reduce(function( m, x ) { return Math.max(m, x.n); }, -1);
					if( lastN >= 0 && window.confirm(t("profile.remove.ask")) ) send("DELETE", "/manual/" + encodeURIComponent(lastN), null);
				};
			})(mine);
			var plus = bar.appendChild(el("button", null, "+1"));
			plus.type = "button";
			plus.title = t("profile.add");
			plus.disabled = st.busy;
			plus.setAttribute("data-focus", "add-" + k);
			plus.onclick = (function( kind ) { return function() { send("POST", "/manual", { kind: kind, note: "" }); }; })(k);
		}
		b.body.appendChild(el("p", "tid_msg", st.msg ? t(st.msg) : ""));
		return b;
	}

	function send( method, path, body ) {
		if( st.busy ) return;
		var a = document.activeElement;
		st.keep = a && root.contains(a) ? a.getAttribute("data-focus") : null;
		st.busy = true;
		st.msg = null;
		render();
		var opt = { method: method, credentials: "same-origin", cache: "no-store" };
		if( body ) {
			opt.headers = { "Content-Type": "application/json" };
			opt.body = JSON.stringify(body);
		}
		fetch("/api/profile/" + encodeURIComponent(st.id) + path, opt).then(function( r ) {
			if( !r.ok ) throw r.status;
			return r.json();
		}).then(function( o ) {
			st.busy = false;
			if( o && Array.isArray(o.manual) ) st.data.manual = o.manual;
			// la estadistica de la contribucion cambia en el servidor: se vuelve a pedir el perfil, sin borrar la pagina
			load(true);
		}).catch(function( code ) {
			st.busy = false;
			st.msg = code == 403 ? "profile.denied" : "profile.failed";
			render();
		});
	}

	/** las anomalias por tipo: solo para un operador (el servidor no las manda a nadie mas) */
	function anomalies( d ) {
		if( !Array.isArray(d.anomalies) ) return null;
		var list = d.anomalies.filter(function( a ) { return typeof a.value == "number" && a.value > 0; });
		if( !list.length ) return null;
		var b = panel(t("profile.anomalies"));
		b.querySelector("h2").appendChild(el("span", "tid_staff", t("profile.staff")));
		var table = b.body.appendChild(el("table", "tid_table"));
		for( var i = 0; i < list.length; i++ ) {
			var row = table.appendChild(el("tr"));
			row.appendChild(el("td", null, tr(list[i].name)));
			row.appendChild(el("td", "val", num(list[i].value)));
			row.appendChild(el("td", "first", list[i].first == null ? t("profile.longago") : t("profile.first").replace("{d}", stamp(list[i].first))));
		}
		return b;
	}

	// ---- la pagina entera

	function message( key, link, linkText ) {
		var b = box(t("nav.profile"));
		b.appendChild(el("p", null, t(key)));
		if( link ) {
			var p = b.appendChild(el("p"));
			var a = p.appendChild(el(typeof link == "function" ? "button" : "a", "smallButton", linkText));
			if( typeof link == "function" ) { a.type = "button"; a.onclick = function() { load(false); }; } else a.href = link;
		}
		return b;
	}

	/** vuelve a pintar la pagina; el foco del teclado se queda en el mismo boton (data-focus) */
	function render() {
		var a = document.activeElement;
		// durante un envio el boton queda desactivado y pierde el foco: st.keep lo recuerda hasta la respuesta
		var f = (a && root.contains(a) ? a.getAttribute("data-focus") : null) || st.keep;
		draw();
		if( !f ) return;
		var list = root.querySelectorAll("[data-focus]");
		for( var i = 0; i < list.length; i++ ) if( list[i].getAttribute("data-focus") == f && !list[i].disabled ) {
			list[i].focus();
			break;
		}
		if( !st.busy ) st.keep = null;
	}

	function draw() {
		root.textContent = "";
		var d = st.data;
		document.title = st.view == "profile" ? d.user.name + " \u00b7 Galaxy55" : "Galaxy55";
		switch( st.view ) {
		case "loading":
			root.appendChild(box(t("nav.profile"))).appendChild(el("p", null, t("play.loading")));
			return;
		case "login":
			var login = st.session && st.session.login ? st.session.login + "?next=" + encodeURIComponent("/profil") : null;
			root.appendChild(login ? message("profile.login", login, t("play.login")) : message("login.disabled"));
			return;
		case "unknown":
			root.appendChild(st.self ? message("profile.unknown.self", "/play", t("nav.play")) : message("profile.unknown"));
			return;
		case "error":
			root.appendChild(message("profile.error", load, t("play.retry")));
			return;
		}
		// dos columnas: la ficha y lo demas a la izquierda, el modulo a la derecha (en el movil: ficha, modulo, lo demas)
		var page = root.appendChild(el("div", "profPage"));
		page.appendChild(el("div", "profSheet")).appendChild(sheet(d));
		page.appendChild(el("div", "profSide")).appendChild(goalsModule(d));
		var main = page.appendChild(el("div", "profMain"));
		main.appendChild(planets(d));
		if( d.staff ) {
			main.appendChild(staffPanel(d));
			var a = anomalies(d);
			if( a ) main.appendChild(a);
		}
	}

	/** quiet: sin la pagina de carga (tras un cambio de un operador) */
	function load( quiet ) {
		if( !quiet ) {
			st.view = "loading";
			render();
		}
		// lang: el idioma de los nombres de los planetas
		var url = "/api/profile/" + encodeURIComponent(st.id) + "?lang=" + encodeURIComponent(G.lang());
		fetch(url, { credentials: "same-origin", cache: "no-store" }).then(function( r ) {
			if( r.status == 404 ) return null;
			if( !r.ok ) throw r.status;
			return r.json();
		}).then(function( o ) {
			if( o == null ) st.view = "unknown";
			else {
				if( !o.user || typeof o.user.name != "string" ) throw "bad";
				// lo que falte, vacio
				o.goals = Array.isArray(o.goals) ? o.goals : [];
				o.groups = Array.isArray(o.groups) ? o.groups : [];
				o.planets = Array.isArray(o.planets) ? o.planets : [];
				o.manual = Array.isArray(o.manual) ? o.manual : [];
				o.staff = o.staff === true;
				st.data = o;
				st.view = "profile";
			}
			render();
		}).catch(function() {
			if( quiet && st.data ) { st.msg = "profile.failed"; render(); return; }
			st.view = "error";
			render();
		});
	}

	var onLang = G.onLang;
	G.onLang = function( l ) {
		if( onLang ) onLang(l);
		render();
		// los nombres de los planetas vienen del servidor en cada idioma
		if( st.view == "profile" && !st.busy ) load(true);
	};

	render();
	G.session().then(function( s ) {
		st.session = s;
		var me = s && s.user ? String(s.user.id) : null;
		var m = /^\/user\/([^\/]+)$/.exec(location.pathname);
		if( m ) {
			try { st.id = decodeURIComponent(m[1]); } catch( e ) { st.id = m[1]; }
		} else if( me ) st.id = me;
		else {
			st.view = "login";
			render();
			return;
		}
		st.self = me != null && me.toLowerCase() == st.id.toLowerCase();
		// Profil en el menu: en blanco en el propio perfil
		var nav = document.querySelector("#siteHeader nav a.profil");
		if( nav ) nav.classList.toggle("current", st.self);
		load(false);
	});
})();
