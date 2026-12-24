/* Drum machine: synthesised with Web Audio, no samples. */
( function () {
	const root = document.querySelector( '.sb-drums' );
	if ( ! root ) return;

	const play = root.querySelector( '.sb-play' );
	const tempo = root.querySelector( '.sb-tempo input' );
	const output = root.querySelector( '.sb-tempo output' );
	const letters = [ ...root.querySelectorAll( '.sb-word span[aria-hidden]' ) ];
	const rows = [ ...root.querySelectorAll( '.sb-steps' ) ];
	const grid = rows.map( ( row ) => [ ...row.children ] );
	const still = window.matchMedia( '(prefers-reduced-motion: reduce)' );
	const isOn = ( cell ) => cell.getAttribute( 'aria-pressed' ) === 'true';

	let ctx, out, noise, timer, frame, step = 0, nextTime = 0, letter = 3, queue = [];

	function setup() {
		ctx = new AudioContext();
		out = ctx.createDynamicsCompressor();
		const master = ctx.createGain();
		master.gain.value = 0.7;
		out.connect( master ).connect( ctx.destination );
		noise = ctx.createBuffer( 1, ctx.sampleRate / 2, ctx.sampleRate );
		const data = noise.getChannelData( 0 );
		for ( let i = 0; i < data.length; i++ ) data[ i ] = Math.random() * 2 - 1;
	}

	function envelope( t, level, length ) {
		const gain = ctx.createGain();
		gain.gain.setValueAtTime( level, t );
		gain.gain.exponentialRampToValueAtTime( 0.001, t + length );
		gain.connect( out );
		return gain;
	}

	function hiss( t, type, freq, level, length ) {
		const src = ctx.createBufferSource();
		const filter = ctx.createBiquadFilter();
		src.buffer = noise;
		filter.type = type;
		filter.frequency.value = freq;
		src.connect( filter ).connect( envelope( t, level, length ) );
		src.start( t );
		src.stop( t + length );
	}

	const sounds = {
		kick( t ) {
			const osc = ctx.createOscillator();
			osc.frequency.setValueAtTime( 170, t );
			osc.frequency.exponentialRampToValueAtTime( 46, t + 0.09 );
			osc.connect( envelope( t, 1, 0.34 ) );
			osc.start( t );
			osc.stop( t + 0.35 );
		},
		hat: ( t ) => hiss( t, 'highpass', 8000, 0.3, 0.07 ),
		clap: ( t ) => [ 0, 0.012, 0.024 ].forEach( ( d ) => hiss( t + d, 'bandpass', 1500, 0.5, d ? 0.16 : 0.03 ) ),
		bass( t ) {
			const osc = ctx.createOscillator();
			const filter = ctx.createBiquadFilter();
			osc.type = 'sawtooth';
			osc.frequency.value = 49;
			filter.type = 'lowpass';
			filter.Q.value = 8;
			filter.frequency.setValueAtTime( 500, t );
			filter.frequency.exponentialRampToValueAtTime( 90, t + 0.12 );
			osc.connect( filter ).connect( envelope( t, 0.4, 0.14 ) );
			osc.start( t );
			osc.stop( t + 0.15 );
		},
	};

	function schedule() {
		// After a throttled background tab, skip ahead instead of catching up in one burst.
		if ( nextTime < ctx.currentTime ) nextTime = ctx.currentTime + 0.05;
		while ( nextTime < ctx.currentTime + 0.12 ) {
			rows.forEach( ( row, r ) => isOn( grid[ r ][ step ] ) && sounds[ row.dataset.track ]( nextTime ) );
			queue.push( { step, time: nextTime } );
			nextTime += 60 / tempo.value / 4;
			step = ( step + 1 ) % 16;
		}
	}

	function draw() {
		let now;
		while ( queue.length && queue[ 0 ].time <= ctx.currentTime ) now = queue.shift().step;
		if ( now !== undefined ) {
			grid.forEach( ( cells ) => cells.forEach( ( cell, i ) => cell.classList.toggle( 'is-now', i === now ) ) );
			if ( isOn( grid[ 0 ][ now ] ) && ! still.matches ) {
				letters[ letter ].classList.remove( 'is-wide' );
				letter = ( letter + 1 ) % letters.length;
				letters[ letter ].classList.add( 'is-wide' );
			}
		}
		frame = requestAnimationFrame( draw );
	}

	function stop() {
		clearInterval( timer );
		cancelAnimationFrame( frame );
		timer = null;
		ctx.suspend();
		grid.flat().forEach( ( cell ) => cell.classList.remove( 'is-now' ) );
		play.textContent = 'Speel af';
	}

	async function start() {
		if ( ! ctx ) setup();
		play.textContent = 'Stop';
		step = 0;
		queue = [];
		timer = setInterval( schedule, 25 );
		await ctx.resume();
		nextTime = ctx.currentTime + 0.05;
		frame = requestAnimationFrame( draw );
	}

	play.addEventListener( 'click', () => ( timer ? stop() : start() ) );
	tempo.addEventListener( 'input', () => { output.textContent = tempo.value + ' bpm'; } );
	root.querySelector( '.sb-clear' ).addEventListener( 'click', () => grid.flat().forEach( ( cell ) => cell.setAttribute( 'aria-pressed', 'false' ) ) );

	root.querySelector( '.sb-seq' ).addEventListener( 'click', ( e ) => {
		const cell = e.target.closest( '.sb-step' );
		if ( cell ) { cell.setAttribute( 'aria-pressed', String( ! isOn( cell ) ) ); focusCell( cell ); }
	} );

	// One tab stop for the grid; arrow keys move inside it.
	function focusCell( cell ) {
		grid.flat().forEach( ( c ) => { c.tabIndex = c === cell ? 0 : -1; } );
		cell.focus();
	}
	const moves = { ArrowLeft: [ 0, -1 ], ArrowRight: [ 0, 1 ], ArrowUp: [ -1, 0 ], ArrowDown: [ 1, 0 ] };
	root.addEventListener( 'keydown', ( e ) => {
		const r = grid.findIndex( ( cells ) => cells.includes( e.target ) );
		if ( r < 0 || ! moves[ e.key ] ) return;
		e.preventDefault();
		const [ dr, ds ] = moves[ e.key ];
		focusCell( grid[ ( r + dr + grid.length ) % grid.length ][ ( grid[ r ].indexOf( e.target ) + ds + 16 ) % 16 ] );
	} );
} )();
