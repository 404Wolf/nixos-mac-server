{lib, ...}: {
  options.my = {
    variables = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = {};
      description = "Shared general variables";
    };
  };
}
