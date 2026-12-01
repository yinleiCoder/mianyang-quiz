#!/usr/bin/env node
// 把 SVG `<style>` 里的 `.class{fill:…}` 内联到元素属性上。
//
// 为什么必须这么做：Flutter 端用 flutter_svg → vector_graphics_compiler，
// 它**不支持 CSS 选择器**（只认元素上的 fill/style 属性），class 里的颜色会被
// 整只丢掉，图形按默认黑色填充。2026-12-01 签到弹窗的熊猫因此是纯黑色。
// 浏览器支持 `<style>`，但为了让两端共用同一份资源、避免"网页正常、客户端黑"，
// 统一把样式内联进资源本身。
//
// 用法：node tool/flatten_svg_css.mjs <目录> [<目录> ...]
// 只处理含 `<style>` 块的 SVG，其余文件原样跳过；可以重复跑。

import { readdir, readFile, writeFile } from "node:fs/promises"
import { join } from "node:path"

const dirs = process.argv.slice(2)
if (dirs.length === 0) {
  console.error("usage: node tool/flatten_svg_css.mjs <dir> [<dir> ...]")
  process.exit(1)
}

const CLASS_TAG =
  /<([a-zA-Z][\w:-]*)((?:[^>"']|"[^"]*"|'[^']*')*?)\s+class="([^"]*)"((?:[^>"']|"[^"]*"|'[^']*')*?)(\/?)>/g

for (const dir of dirs) {
  for (const name of await readdir(dir)) {
    if (!name.toLowerCase().endsWith(".svg")) continue
    const path = join(dir, name)
    const src = await readFile(path, "utf8")
    const style = src.match(/<style[^>]*>([\s\S]*?)<\/style>/i)
    if (!style) continue

    const rules = new Map()
    for (const m of style[1].matchAll(/\.([\w-]+)\s*\{([^}]*)\}/g)) {
      const decls = {}
      for (const d of m[2].split(";")) {
        const i = d.indexOf(":")
        if (i < 0) continue
        decls[d.slice(0, i).trim()] = d.slice(i + 1).trim()
      }
      rules.set(m[1], decls)
    }

    const out = src
      .replace(style[0], "")
      .replace(CLASS_TAG, (_, tag, before, classes, after, selfClose) => {
        const decls = {}
        for (const cls of classes.split(/\s+/)) {
          Object.assign(decls, rules.get(cls) ?? {})
        }
        let attrs = `${before}${after}`
        for (const [prop, value] of Object.entries(decls)) {
          // 元素自己已经写了同名属性时以元素为准（与 CSS 优先级无关，这里只是防重复）
          if (new RegExp(`(^|\\s)${prop}\\s*=`).test(attrs)) continue
          attrs += ` ${prop}="${value}"`
        }
        return `<${tag}${attrs}${selfClose}>`
      })

    await writeFile(path, out)
    console.log(`flattened: ${path}`)
  }
}
