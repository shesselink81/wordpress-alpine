<?php
/**
 * Gigs: a small post type with date, venue, city and link.
 */

defined( 'ABSPATH' ) || exit;

const SABOSSI_GIG_FIELDS = array(
	'gig_date'  => array( 'Datum', 'date' ),
	'gig_venue' => array( 'Locatie', 'text' ),
	'gig_city'  => array( 'Plaats', 'text' ),
	'gig_url'   => array( 'Link naar tickets of info', 'url' ),
);

add_action( 'init', function () {
	register_post_type( 'gig', array(
		'labels'               => array(
			'name'          => 'Agenda',
			'singular_name' => 'Optreden',
			'add_new'       => 'Optreden toevoegen',
			'add_new_item'  => 'Optreden toevoegen',
			'edit_item'     => 'Optreden bewerken',
			'not_found'     => 'Nog geen optredens. Voeg het eerste toe.',
		),
		'public'               => false,
		'show_ui'              => true,
		'menu_icon'            => 'dashicons-calendar-alt',
		'menu_position'        => 5,
		'supports'             => array( 'title' ),
		'register_meta_box_cb' => function () {
			add_meta_box( 'sabossi-gig', 'Gegevens', 'sabossi_gig_box', 'gig', 'normal', 'high' );
		},
	) );
} );

function sabossi_gig_box( WP_Post $post ): void {
	wp_nonce_field( 'sabossi_gig', 'sabossi_gig_nonce' );
	foreach ( SABOSSI_GIG_FIELDS as $key => list( $label, $type ) ) {
		printf(
			'<p><label for="%1$s"><strong>%2$s</strong></label><br><input class="regular-text" type="%3$s" id="%1$s" name="%1$s" value="%4$s"%5$s></p>',
			esc_attr( $key ),
			esc_html( $label ),
			esc_attr( $type ),
			esc_attr( get_post_meta( $post->ID, $key, true ) ),
			'gig_date' === $key ? ' required' : ''
		);
	}
	echo '<p>De titel is de naam van het feest. Optredens verdwijnen na de datum vanzelf van de site.</p>';
}

add_action( 'save_post_gig', function ( int $id ) {
	$nonce = sanitize_text_field( wp_unslash( $_POST['sabossi_gig_nonce'] ?? '' ) );
	if ( ! wp_verify_nonce( $nonce, 'sabossi_gig' ) || ! current_user_can( 'edit_post', $id ) ) {
		return;
	}
	foreach ( SABOSSI_GIG_FIELDS as $key => list( , $type ) ) {
		$raw   = wp_unslash( $_POST[ $key ] ?? '' );
		$value = 'url' === $type ? esc_url_raw( $raw ) : sanitize_text_field( $raw );
		if ( 'date' === $type && ! preg_match( '/^\d{4}-\d{2}-\d{2}$/', $value ) ) {
			$value = '';
		}
		update_post_meta( $id, $key, $value );
	}
} );

add_filter( 'manage_gig_posts_columns', function ( array $columns ): array {
	unset( $columns['date'] );
	return $columns + array( 'gig_date' => 'Datum', 'gig_venue' => 'Locatie' );
} );

add_action( 'manage_gig_posts_custom_column', function ( string $column, int $id ) {
	echo esc_html( get_post_meta( $id, $column, true ) );
}, 10, 2 );

/** Upcoming gigs, soonest first. A night runs past midnight, so keep yesterday until noon. */
function sabossi_upcoming_gigs(): array {
	return get_posts( array(
		'post_type'   => 'gig',
		'numberposts' => 50,
		'meta_key'    => 'gig_date',
		'orderby'     => 'meta_value',
		'order'       => 'ASC',
		'meta_query'  => array(
			array(
				'key'     => 'gig_date',
				'value'   => current_datetime()->modify( '-12 hours' )->format( 'Y-m-d' ),
				'compare' => '>=',
			),
		),
	) );
}
