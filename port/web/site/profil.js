// Page Profil : /profil (la cuenta conectada) y /user/<id Eternaltwin> (la de cualquiera, publica). Lo que el servidor Eternaltwin
// sabe de un explorador (GET /api/profile/<id>): distinciones, estadisticas, planetas descubiertos y contribuciones. Si el
// visitante es operador (staff en la respuesta), el servidor anade las anomalias por tipo y la pagina el panel de las
// contribuciones (POST y DELETE /api/profile/<id>/manual, que el servidor niega a los demas). Una estadistica a 0 no se ensena nunca.
(function() {
	"use strict";
	if( document.documentElement.className.split(" ").indexOf("on-profil") < 0 ) return;
	var G = window.G55;
	var t = G.t;
	var root = document.getElementById("profil");
	var PAGE = 20;
	var KINDS = ["block", "planet", "idea"];
	// los iconos de las contribuciones: kube, planeta con su anillo, bombilla
	var KIND_ICONS = {
		block: '<path d="M12 2.5l8.5 4.75v9.5L12 21.5l-8.5-4.75v-9.5zM3.5 7.25L12 12l8.5-4.75M12 12v9.5"/>',
		planet: '<circle cx="12" cy="12" r="6.5"/><ellipse cx="12" cy="12" rx="11" ry="3.4" transform="rotate(-20 12 12)"/>',
		idea: '<path d="M9.5 18h5M10.5 21h3M12 3a6 6 0 0 0-3.6 10.8c.7.6 1.1 1.3 1.1 2.2h5c0-.9.4-1.6 1.1-2.2A6 6 0 0 0 12 3z"/>'
	};
	// view: loading, login, unknown, error o profile
	var st = { view: "loading", id: null, self: false, session: null, data: null, shown: PAGE, busy: false, msg: null, copied: 0,
		draft: { kind: "block", note: "" }, focus: false };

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
	/** la fecha de algo, o el pasado sin fecha (lo importado de antes del perfil) */
	function when( ms ) { return el("span", ms == null ? "date far" : "date", ms == null ? t("profile.longago") : stamp(ms)); }

	/** una imagen de 32 px; si no se puede cargar, la de repuesto o una estrella */
	function icon( src, spare ) {
		if( !src && !spare ) return el("span", "profIco none");
		var img = el("img", "profIco");
		img.alt = "";
		img.width = img.height = 32;
		img.onerror = function() {
			if( spare && img.getAttribute("src") != spare ) img.src = spare;
			else if( img.parentNode ) img.parentNode.replaceChild(el("span", "profIco none"), img);
		};
		img.src = src || spare;
		return img;
	}

	function planetIcon( biome ) {
		var ok = typeof biome == "string" && /^[a-z0-9]+$/.test(biome);
		return icon("/site/img/planets/" + (ok ? biome : "unknown") + ".png", "/site/img/planets/unknown.png");
	}

	function portal() {
		var s = st.session;
		return s && typeof s.portal == "string" && /^https?:\/\//.test(s.portal) ? s.portal.replace(/\/+$/, "") : "https://eternaltwin.org";
	}

	function box( title, count ) {
		var b = el("div", "sbox");
		var h = b.appendChild(el("h2", null, title));
		if( count ) h.appendChild(el("span", "profCount", num(count)));
		return b;
	}

	function none( b, key ) { b.appendChild(el("p", "profNone", t(key))); }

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

	// ---- las partes de la pagina

	function header( d ) {
		var b = box(d.user.name);
		b.classList.add("profHead");
		var info = b.appendChild(el("div", "profInfo"));
		if( d.online ) info.appendChild(el("span", "profOnline", t("profile.online")));
		else if( d.last ) info.appendChild(el("span", null, t("profile.last").replace("{d}", ago(d.last))));
		if( d.since ) info.appendChild(el("span", null, t("profile.since").replace("{d}", day(d.since))));
		var links = b.appendChild(el("div", "profLinks"));
		var a = links.appendChild(el("a", "smallButton", t("profile.etwin")));
		a.href = portal() + "/users/" + encodeURIComponent(d.user.id);
		a.target = "_blank";
		a.rel = "noopener";
		if( st.self ) {
			var c = links.appendChild(el("button", "smallButton", t(st.copied ? "profile.copied" : "profile.copy")));
			c.type = "button";
			c.onclick = copyLink;
		}
		return b;
	}

	function goals( d ) {
		var b = box(t("profile.goals"), d.goals.length);
		if( !d.goals.length ) { none(b, "profile.goals.none"); return b; }
		var grid = b.appendChild(el("div", "profGoals"));
		for( var i = 0; i < d.goals.length; i++ ) {
			var g = d.goals[i], r = Math.max(0, Math.min(8, g.rarity | 0));
			var c = grid.appendChild(el("div", "profBox profGoal" + (r >= 5 ? " rare" : "")));
			c.appendChild(icon(g.icon));
			var txt = c.appendChild(el("div", "txt"));
			txt.appendChild(el("div", "name", tr(g.title)));
			var desc = tr(g.description);
			if( desc ) txt.appendChild(el("div", "desc", desc));
			var foot = txt.appendChild(el("div", "foot"));
			foot.appendChild(when(g.at));
			if( r > 0 ) {
				var pips = foot.appendChild(el("span", "rarity", new Array(r + 1).join("\u25c6")));
				pips.title = t("profile.rarity").replace("{n}", r);
			}
		}
		return b;
	}

	function stats( d ) {
		var b = box(t("profile.stats")), any = false;
		for( var i = 0; i < d.groups.length; i++ ) {
			var g = d.groups[i];
			var list = (g.stats || []).filter(function( s ) { return typeof s.value == "number" && s.value > 0; });
			if( !list.length ) continue;
			any = true;
			b.appendChild(el("h3", "profGroup", tr(g.name)));
			var grid = b.appendChild(el("div", "profStats"));
			for( var j = 0; j < list.length; j++ ) {
				var row = grid.appendChild(el("div", "profBox profStat"));
				row.appendChild(icon(list[j].icon));
				row.appendChild(el("span", "name", tr(list[j].name)));
				row.appendChild(el("span", "val", num(list[j].value)));
			}
		}
		if( !any ) none(b, "profile.stats.none");
		return b;
	}

	/** "chez Bob": el nombre del dueño con el enlace a su perfil (sin id, el nombre solo) */
	function ownerLine( o ) {
		var line = el("div", "sub owner"), parts = t("profile.owner").split("{n}");
		line.appendChild(document.createTextNode(parts[0]));
		var who;
		if( o.id ) {
			who = el("a", null, o.name);
			who.href = "/user/" + encodeURIComponent(o.id);
		} else who = el("b", null, o.name);
		line.appendChild(who);
		if( parts.length > 1 ) line.appendChild(document.createTextNode(parts[1]));
		return line;
	}

	function planets( d ) {
		var b = box(t("profile.planets"), d.planets.length);
		if( !d.planets.length ) { none(b, "profile.planets.none"); return b; }
		var ul = b.appendChild(el("ul", "profPlanets"));
		var n = Math.min(st.shown, d.planets.length);
		for( var i = 0; i < n; i++ ) {
			var p = d.planets[i];
			var li = ul.appendChild(el("li"));
			li.appendChild(planetIcon(p.biome));
			var txt = li.appendChild(el("div", "txt"));
			txt.appendChild(el("div", "name", p.name));
			var sub = txt.appendChild(el("div", "sub"));
			var type = tr(p.type);
			if( type ) sub.appendChild(document.createTextNode(type + " \u00b7 "));
			sub.appendChild(when(p.at));
			if( !p.own && p.owner && p.owner.name ) txt.appendChild(ownerLine(p.owner));
		}
		if( n < d.planets.length ) {
			var more = b.appendChild(el("p", "profMore")).appendChild(el("button", "smallButton", t("kubes.more")));
			more.type = "button";
			more.onclick = function() { st.shown += PAGE; render(); };
		}
		return b;
	}

	function kindIcon( k ) {
		var s = el("span");
		s.innerHTML = '<svg viewBox="0 0 24 24" aria-hidden="true">' + (KIND_ICONS[k] || KIND_ICONS.idea) + "</svg>";
		return s.firstChild;
	}

	/** las contribuciones (blocs, planetas, bugs e ideas): las da un operador desde aqui */
	function manual( d ) {
		if( !d.manual.length && !d.staff ) return null;
		var b = box(t("profile.manual"), d.manual.length);
		var list = d.manual.slice().sort(function( x, y ) { return (y.at || 0) - (x.at || 0); });
		if( list.length ) {
			var ul = b.appendChild(el("ul", "profManual"));
			for( var i = 0; i < list.length; i++ ) ul.appendChild(manualRow(list[i], d.staff));
		}
		if( d.staff ) b.appendChild(staffForm());
		return b;
	}

	function manualRow( m, staff ) {
		var li = el("li", "profBox");
		li.appendChild(kindIcon(m.kind));
		var txt = li.appendChild(el("div", "txt"));
		var label = KINDS.indexOf(m.kind) >= 0 ? t("profile.kind." + m.kind) : String(m.kind);
		txt.appendChild(el("div", "name", label));
		if( m.note ) txt.appendChild(el("div", "note", m.note));
		txt.appendChild(when(m.at));
		if( staff ) {
			var x = li.appendChild(el("button", "remove", "\u00d7"));
			x.type = "button";
			x.title = t("profile.remove");
			x.setAttribute("aria-label", t("profile.remove"));
			x.disabled = st.busy;
			x.onclick = function() {
				if( window.confirm(t("profile.remove.ask") + "\n\n" + label + (m.note ? " : " + m.note : "")) )
					send("DELETE", "/manual/" + encodeURIComponent(m.n), null);
			};
		}
		return li;
	}

	function staffForm() {
		var f = el("form", "profStaff");
		f.appendChild(el("span", "profTag", t("profile.staff")));
		var sel = f.appendChild(el("select"));
		for( var i = 0; i < KINDS.length; i++ ) {
			var o = sel.appendChild(el("option", null, t("profile.kind." + KINDS[i])));
			o.value = KINDS[i];
		}
		sel.value = st.draft.kind;
		sel.onchange = function() { st.draft.kind = sel.value; };
		var note = f.appendChild(el("input"));
		note.type = "text";
		note.maxLength = 120;
		note.placeholder = t("profile.note");
		note.setAttribute("aria-label", t("profile.note"));
		note.value = st.draft.note;
		note.oninput = function() { st.draft.note = note.value; };
		var add = f.appendChild(el("button", "smallButton", "+1"));
		add.type = "submit";
		add.disabled = st.busy;
		f.appendChild(el("span", "profMsg", st.msg ? t(st.msg) : ""));
		f.onsubmit = function( e ) {
			e.preventDefault();
			st.focus = true;
			send("POST", "/manual", { kind: sel.value, note: note.value.trim() });
		};
		// tras un +1, el cursor vuelve a la nota (para otro)
		if( st.focus && !st.busy ) setTimeout(function() { st.focus = false; note.focus(); }, 0);
		return f;
	}

	function send( method, path, body ) {
		if( st.busy ) return;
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
			if( body ) st.draft.note = "";
			render();
		}).catch(function( code ) {
			st.busy = false;
			st.msg = code == 403 ? "profile.denied" : "profile.failed";
			render();
		});
	}

	/** las anomalias por tipo: solo para un operador (el servidor no las manda a nadie mas) */
	function anomalies( d ) {
		if( !d.staff || !Array.isArray(d.anomalies) ) return null;
		var list = d.anomalies.filter(function( a ) { return typeof a.value == "number" && a.value > 0; });
		if( !list.length ) return null;
		var b = box(t("profile.anomalies"), 0);
		b.querySelector("h2").appendChild(el("span", "profTag", t("profile.staff")));
		var table = b.appendChild(el("table", "profTable"));
		for( var i = 0; i < list.length; i++ ) {
			var tr0 = table.appendChild(el("tr"));
			tr0.appendChild(el("td", null, tr(list[i].name)));
			tr0.appendChild(el("td", "val", num(list[i].value)));
			tr0.appendChild(el("td", "first", list[i].first == null ? t("profile.longago") : t("profile.first").replace("{d}", stamp(list[i].first))));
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
			if( typeof link == "function" ) { a.type = "button"; a.onclick = link; } else a.href = link;
		}
		return b;
	}

	function render() {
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
		root.appendChild(header(d));
		root.appendChild(goals(d));
		var m = manual(d);
		if( m ) root.appendChild(m);
		var cols = root.appendChild(el("div", "cols"));
		cols.appendChild(stats(d));
		cols.appendChild(planets(d));
		var a = anomalies(d);
		if( a ) root.appendChild(a);
	}

	function load() {
		st.view = "loading";
		render();
		fetch("/api/profile/" + encodeURIComponent(st.id), { credentials: "same-origin", cache: "no-store" }).then(function( r ) {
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
			st.view = "error";
			render();
		});
	}

	var onLang = G.onLang;
	G.onLang = function( l ) {
		if( onLang ) onLang(l);
		render();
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
		load();
	});
})();
