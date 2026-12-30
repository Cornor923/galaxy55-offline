/**
 * Teclado del jugador: AZERTY o no (Keys.setAzerty), para las teclas por defecto que cambian de sitio (avanzar, izquierda y el
 * Kubindex). En el PC lo dice el sistema. En el navegador, getLayoutMap donde lo hay (Chrome, Edge); si no, el idioma del navegador
 * hasta que una tecla pulsada lo aclara. Las pruebas (--script, --shot) no miran el del PC, para salir igual en todos: son QWERTY,
 * o --keyboard=azerty (--keyboard=auto: el de este PC).
 */
class KeyLayout {

	public static function init( test : Bool ) {
		for( a in Sys.args() )
			if( StringTools.startsWith(a, "--keyboard=") ) {
				if( a.substr(11) == "auto" ) {
					test = false;
					break;
				}
				Keys.setAzerty(a.substr(11) == "azerty");
				return;
			}
		if( test ) return;
		#if web
		var l = js.Browser.navigator.language == null ? "" : js.Browser.navigator.language.toLowerCase();
		Keys.setAzerty(l == "fr" || l == "fr-fr" || l == "fr-be");
		try {
			var kb : Dynamic = Reflect.field(js.Browser.navigator, "keyboard");
			if( kb != null && kb.getLayoutMap != null ) kb.getLayoutMap().then(function(m) learned("KeyQ", m.get("KeyQ")), function(_) {});
		} catch( e : Dynamic ) {}
		// antes que el juego: la tecla que lo aclara ya cuenta con el teclado bueno
		js.Browser.window.addEventListener("keydown", function( e : js.html.KeyboardEvent ) {
			if( !e.ctrlKey && !e.altKey && !e.metaKey ) learned(e.code, e.key);
		}, true);
		#else
		detect();
		hxd.System.onKeyboardLayoutChange = detect;
		#end
	}

	#if web
	/** la tecla de ese sitio (KeyboardEvent.code, el de un QWERTY) escribe key: donde un QWERTY tiene la Q, un AZERTY tiene la A */
	static function learned( code : String, key : String ) {
		if( key == null ) return;
		var k = key.toLowerCase();
		if( code == "KeyQ" && (k == "a" || k == "q") ) Keys.setAzerty(k == "a");
		else if( code == "KeyA" && (k == "a" || k == "q") ) Keys.setAzerty(k == "q");
	}
	#else
	static function detect() Keys.setAzerty(hxd.System.getKeyboardLayout() == AZERTY);
	#end
}
