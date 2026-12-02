{
  pkgs,
  config,
  lib,
  isLinux,
  ...
}:
let
  cfg = config.hmProfiles.dev;
  isFull = cfg.tier != "lite";
  isDaily = cfg.tier == "daily";

  tesseract = pkgs.tesseract.override {
    enableLanguages = [
      "eng"
      "chi_sim"
      "chi_sim_vert"
      "chi_tra"
      "chi_tra_vert"
      "jpn"
      "jpn_vert"
      "kor"
      "kor_vert"
      "osd" # 方向与文字系统检测
    ];
  };

  pyPackages =
    ps:
    (lib.optionals isFull (
      with ps;
      [
        # 基础
        ipython
        rich
        typer
        click
        pydantic
        python-dotenv
        loguru
        tqdm

        # Web 请求 / 抓取
        requests
        httpx
        aiohttp
        beautifulsoup4
        lxml
        feedparser

        # 文本 / 格式
        pyyaml
        tomlkit
        markdown
        jinja2

        # 时间 / 文件 / 系统
        python-dateutil
        pytz
        platformdirs
        watchdog
        pathspec

        # 压缩 / 归档 / 文件识别
        python-magic
        send2trash

        # 测试和脚本质量
        pytest
        ruff
        black
      ]
    ))
    ++ (lib.optionals isDaily (
      with ps;
      [
        # 数据处理
        numpy
        pandas
        polars
        pyarrow
        duckdb
        sqlalchemy
        matplotlib

        # Excel / CSV / 表格
        openpyxl
        xlsxwriter
        xlrd
        odfpy
        tabulate

        # Word / PPT
        python-docx
        python-pptx

        # PDF / OCR
        pypdf
        (pymupdf.override {
          mupdf = pkgs.mupdf.override { inherit tesseract; };
        })
        pdfplumber
        reportlab

        # 图像处理 / OCR 前处理
        pillow
        qrcode
      ]
      ++ lib.optionals isLinux [
        imageio
      ]
    ))
    ++ (lib.concatMap (f: f ps) cfg.pythonExtraPackages);

  hasCustomPackages = isFull || isDaily || cfg.pythonExtraPackages != [ ];
  python = if hasCustomPackages then pkgs.python3.withPackages pyPackages else pkgs.python3;
in
{
  options.hmProfiles.dev.pythonExtraPackages = lib.mkOption {
    type = lib.types.listOf (lib.types.functionTo (lib.types.listOf lib.types.package));
    default = [ ];
    description = "Extra Python packages (list of `ps: with ps; [ ... ]`) to include in the Python environment.";
  };

  config = {
    home.packages =
      [
        python
      ]
      ++ lib.optionals isFull [
        pkgs.uv
      ]
      ++ lib.optionals isDaily [
        # 让 PyMuPDF 通过 PATH 上的 tesseract 找到 OCR 模型。
        tesseract
      ];
  };
}
