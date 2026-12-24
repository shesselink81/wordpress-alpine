( function ( blocks, element, ServerSideRender, blockEditor ) {
	[ [ 'sabossi/drums', 'Sabossi drumcomputer', 'controls-volumeon' ], [ 'sabossi/agenda', 'Sabossi agenda', 'calendar-alt' ] ].forEach( function ( b ) {
		blocks.registerBlockType( b[ 0 ], {
			apiVersion: 3,
			title: b[ 1 ],
			icon: b[ 2 ],
			category: 'theme',
			edit: function () {
				return element.createElement( 'div', blockEditor.useBlockProps( { inert: 'true' } ), element.createElement( ServerSideRender, { block: b[ 0 ] } ) );
			},
			save: function () { return null; },
		} );
	} );
} )( window.wp.blocks, window.wp.element, window.wp.serverSideRender, window.wp.blockEditor );
