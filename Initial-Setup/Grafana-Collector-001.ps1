# 2. Write the config, then open it to paste the token
@'
logging {
  level = "warn"
}

prometheus.exporter.windows "srv" {
  enabled_collectors = ["textfile", "os", "service", "logical_disk", "memory"]

  textfile {
    directories = ["C:\\Program Files\\GrafanaLabs\\Alloy\\textfile_inputs"]
  }

  service {
    include = "SERVICE1|SERVICE2"
  }

  logical_disk {
    include = "[A-Z]:"
  }
}

prometheus.scrape "srv" {
  targets         = prometheus.exporter.windows.srv.targets
  scrape_interval = "60s"
  forward_to      = [prometheus.remote_write.cloud.receiver]
}

prometheus.remote_write "cloud" {
  external_labels = { site = "SITE-NAME" }

  endpoint {
    url = "PROM_URL_HERE"

    basic_auth {
      username = "USERNAME_HERE"
      password = "TOKEN_HERE"
    }
  }
}
'@ | Set-Content -Encoding ascii "C:\Program Files\GrafanaLabs\Alloy\config.alloy"

notepad "C:\Program Files\GrafanaLabs\Alloy\config.alloy"