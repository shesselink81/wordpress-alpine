<?php
/**
 * Sabossi theme: assets, gigs and the two dynamic blocks.
 */

defined( 'ABSPATH' ) || exit;

require __DIR__ . '/inc/gigs.php';
require __DIR__ . '/inc/blocks.php';

add_action( 'after_setup_theme', function () {
	add_editor_style( 'style.css' );
} );

add_action( 'wp_enqueue_scripts', function () {
	wp_enqueue_style( 'sabossi', get_stylesheet_uri(), array(), wp_get_theme()->get( 'Version' ) );
} );

add_action( 'init', function () {
	register_block_pattern_category( 'sabossi', array( 'label' => 'Sabossi' ) );
} );
