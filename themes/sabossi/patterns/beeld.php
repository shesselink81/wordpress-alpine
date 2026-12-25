<?php
/**
 * Title: Beeld, foto's en video
 * Slug: sabossi/beeld
 * Categories: sabossi
 */

// The photos and videos are not in this public repository (see themes/README.md).
if ( ! file_exists( get_theme_file_path( 'assets/media/achter-de-decks.webp' ) ) ) {
	return;
}
?>
<!-- wp:group {"anchor":"beeld","className":"sb-section sb-media","layout":{"type":"default"}} -->
<div class="wp-block-group sb-section sb-media" id="beeld"><!-- wp:heading -->
<h2 class="wp-block-heading">Beeld</h2>
<!-- /wp:heading -->
<!-- wp:columns -->
<div class="wp-block-columns"><!-- wp:column -->
<div class="wp-block-column"><!-- wp:image {"aspectRatio":"4/5","scale":"cover"} -->
<figure class="wp-block-image"><img src="<?php echo esc_url( get_theme_file_uri( 'assets/media/achter-de-decks.webp' ) ); ?>" alt="Sabossi achter de decks voor een groot ledscherm" style="aspect-ratio:4/5;object-fit:cover"/><figcaption class="wp-element-caption">Foto: <a href="https://www.instagram.com/a_camera_without_a_cause/">@a_camera_without_a_cause</a></figcaption></figure>
<!-- /wp:image --></div>
<!-- /wp:column -->
<!-- wp:column -->
<div class="wp-block-column"><!-- wp:image {"aspectRatio":"4/5","scale":"cover"} -->
<figure class="wp-block-image"><img src="<?php echo esc_url( get_theme_file_uri( 'assets/media/b2b-djoey.webp' ) ); ?>" alt="Sabossi en DJoey samen achter de decks boven grote witte letters twidl" style="aspect-ratio:4/5;object-fit:cover"/><figcaption class="wp-element-caption">Back-to-back met DJoey bij twidl</figcaption></figure>
<!-- /wp:image --></div>
<!-- /wp:column -->
<!-- wp:column -->
<div class="wp-block-column"><!-- wp:image {"aspectRatio":"4/5","scale":"cover"} -->
<figure class="wp-block-image"><img src="<?php echo esc_url( get_theme_file_uri( 'assets/media/in-de-bus.webp' ) ); ?>" alt="Sabossi draait op een controller in een bus" style="aspect-ratio:4/5;object-fit:cover"/><figcaption class="wp-element-caption">In de bus naar Dockyard Festival</figcaption></figure>
<!-- /wp:image --></div>
<!-- /wp:column --></div>
<!-- /wp:columns -->
<!-- wp:columns -->
<div class="wp-block-columns"><!-- wp:column {"width":"75.85%"} -->
<div class="wp-block-column" style="flex-basis:75.85%"><!-- wp:video {"playsInline":true} -->
<figure class="wp-block-video"><video controls poster="<?php echo esc_url( get_theme_file_uri( 'assets/media/publiek.webp' ) ); ?>" preload="none" src="<?php echo esc_url( get_theme_file_uri( 'assets/media/publiek.mp4' ) ); ?>" playsinline></video><figcaption class="wp-element-caption">Het publiek, gezien vanaf de decks</figcaption></figure>
<!-- /wp:video --></div>
<!-- /wp:column -->
<!-- wp:column {"width":"24.15%"} -->
<div class="wp-block-column" style="flex-basis:24.15%"><!-- wp:video {"playsInline":true} -->
<figure class="wp-block-video"><video controls poster="<?php echo esc_url( get_theme_file_uri( 'assets/media/tunnelbeats.webp' ) ); ?>" preload="none" src="<?php echo esc_url( get_theme_file_uri( 'assets/media/tunnelbeats.mp4' ) ); ?>" playsinline></video><figcaption class="wp-element-caption">Voor TunnelBeats</figcaption></figure>
<!-- /wp:video --></div>
<!-- /wp:column --></div>
<!-- /wp:columns --></div>
<!-- /wp:group -->
