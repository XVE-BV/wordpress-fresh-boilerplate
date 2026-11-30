<?php
/**
 * Plugin Name: Local mail catcher
 * Description: In the local environment, all mail WordPress sends lands in Mailcatcher (https://mail.<domain>/).
 */

if (wp_get_environment_type() !== 'local') {
    return;
}

add_action('phpmailer_init', static function ($phpmailer) {
    $phpmailer->isSMTP();
    $phpmailer->Host = 'mailcatcher';
    $phpmailer->Port = 1025;
    $phpmailer->SMTPAuth = false;
    $phpmailer->SMTPAutoTLS = false;
});
