{ config, ... }:
{
  sops.secrets.smtp_host.sopsFile = ../../secrets/services/blog.yaml;
  sops.secrets.smtp_user.sopsFile = ../../secrets/services/blog.yaml;
  sops.secrets.smtp_password.sopsFile = ../../secrets/services/blog.yaml;

  sops.templates.blog_environment.content = ''
    SMTP_HOST=${config.sops.placeholder.smtp_host}
    SMTP_USER=${config.sops.placeholder.smtp_user}
    SMTP_PASS=${config.sops.placeholder.smtp_password}
  '';
}