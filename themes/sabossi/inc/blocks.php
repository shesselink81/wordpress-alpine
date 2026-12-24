<?php
/**
 * Dynamic blocks: sabossi/drums (wordmark + drum machine) and sabossi/agenda.
 */

defined( 'ABSPATH' ) || exit;

add_action( 'init', function () {
	$version = wp_get_theme()->get( 'Version' );
	wp_register_script( 'sabossi-drums', get_theme_file_uri( 'assets/drums.js' ), array(), $version, array( 'strategy' => 'defer' ) );
	wp_register_script( 'sabossi-editor', get_theme_file_uri( 'assets/editor.js' ), array( 'wp-blocks', 'wp-element', 'wp-server-side-render', 'wp-block-editor' ), $version, true );

	register_block_type( 'sabossi/drums', array(
		'api_version'           => 3,
		'title'                 => 'Sabossi drumcomputer',
		'category'              => 'theme',
		'supports'              => array( 'html' => false, 'multiple' => false ),
		'editor_script_handles' => array( 'sabossi-editor' ),
		'view_script_handles'   => array( 'sabossi-drums' ),
		'render_callback'       => 'sabossi_render_drums',
	) );
	register_block_type( 'sabossi/agenda', array(
		'api_version'           => 3,
		'title'                 => 'Sabossi agenda',
		'category'              => 'theme',
		'supports'              => array( 'html' => false ),
		'editor_script_handles' => array( 'sabossi-editor' ),
		'render_callback'       => 'sabossi_render_agenda',
	) );
} );

function sabossi_render_drums(): string {
	$tracks = array(
		'kick' => array( 'Kick', array( 0, 4, 8, 12 ) ),
		'hat'  => array( 'Hi-hat', array( 2, 6, 10, 14 ) ),
		'clap' => array( 'Clap', array( 4, 12 ) ),
		'bass' => array( 'Bas', array( 2, 3, 6, 7, 10, 11, 14 ) ),
	);
	ob_start();
	?>
	<div class="sb-drums">
		<h1 class="sb-word"><span class="screen-reader-text">Sabossi</span><?php
		foreach ( str_split( 'SABOSSI' ) as $i => $letter ) {
			printf( '<span aria-hidden="true"%s>%s</span>', 3 === $i ? ' class="is-wide"' : '', esc_html( $letter ) );
		}
		?></h1>
		<p class="sb-lead">Techno-dj uit Hengelo.</p>
		<div class="sb-seq" role="group" aria-label="Drumcomputer">
			<div class="sb-seq__bar">
				<button type="button" class="sb-play">Speel af</button>
				<label class="sb-tempo">Tempo <input type="range" min="120" max="155" value="138"><output>138 bpm</output></label>
				<button type="button" class="sb-clear">Leegmaken</button>
			</div>
			<?php foreach ( $tracks as $id => list( $label, $on ) ) : ?>
			<div class="sb-track">
				<span><?php echo esc_html( $label ); ?></span>
				<div class="sb-steps" data-track="<?php echo esc_attr( $id ); ?>">
					<?php
					for ( $s = 0; $s < 16; $s++ ) {
						printf(
							'<button type="button" class="sb-step" tabindex="%d" aria-pressed="%s" aria-label="%s"></button>',
							'kick' === $id && 0 === $s ? 0 : -1,
							in_array( $s, $on, true ) ? 'true' : 'false',
							esc_attr( sprintf( '%s, stap %d', $label, $s + 1 ) )
						);
					}
					?>
				</div>
			</div>
			<?php endforeach; ?>
		</div>
	</div>
	<?php
	return ob_get_clean();
}

function sabossi_render_agenda(): string {
	$gigs = sabossi_upcoming_gigs();
	if ( ! $gigs ) {
		return '<p>Er staan nu geen optredens gepland. Nieuwe data verschijnen eerst op <a href="https://www.instagram.com/djsabossi/">Instagram</a>.</p>';
	}
	$html = '';
	foreach ( $gigs as $gig ) {
		$date  = get_post_meta( $gig->ID, 'gig_date', true );
		$url   = get_post_meta( $gig->ID, 'gig_url', true );
		$place = implode( ', ', array_filter( array( get_post_meta( $gig->ID, 'gig_venue', true ), get_post_meta( $gig->ID, 'gig_city', true ) ) ) );
		$day   = date_create_immutable( $date, wp_timezone() );
		$html .= sprintf(
			'<li><time datetime="%s">%s</time><div><strong>%s</strong>%s</div>%s</li>',
			esc_attr( $date ),
			esc_html( wp_date( 'D j M Y', $day->getTimestamp() ) ),
			esc_html( get_the_title( $gig ) ),
			$place ? '<br><span>' . esc_html( $place ) . '</span>' : '',
			$url ? sprintf( '<a href="%s">Tickets en info<span class="screen-reader-text"> voor %s</span></a>', esc_url( $url ), esc_html( get_the_title( $gig ) ) ) : ''
		);
	}
	return '<ul class="sb-gigs">' . $html . '</ul>';
}
