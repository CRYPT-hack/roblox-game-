const validator = require("gltf-validator"), fs = require("fs");
(async function () {
  const path = "assets/visual/Ships/";
  const files = fs.readdirSync(path).filter(name => name.endsWith(".glb"));
  if(files.length !== 12) throw Error("Expected 12 faction files");
  for (const name of files) {
    const {issues, info} = await validator.validateBytes(fs.readFileSync(path + name));
    console.log(name, issues.numErrors, "errors", issues.numWarnings, "warnings", info.totalTriangleCount, "triangles", info.maxUVs, "UV set");
    if (issues.numErrors || issues.numWarnings || info.maxUVs !== 1) throw Error(JSON.stringify(issues.messages.slice(0, 2)));
  }
})();
