-- Shared hot-updatable Lua UI component library (`aoqi.kit`).
-- Built solely on the controlled `ui_box` and `canvas_scene` primitives.

local Kit = {}

local SQRT3 = math.sqrt(3)

local function merge(base, extra)
  local out = {}
  if type(base) == "table" then
    for k, v in pairs(base) do
      out[k] = v
    end
  end
  if type(extra) == "table" then
    for k, v in pairs(extra) do
      out[k] = v
    end
  end
  return out
end

local function contains(list, value)
  if type(list) ~= "table" then
    return false
  end
  for _, v in ipairs(list) do
    if v == value then
      return true
    end
  end
  return false
end

local function copyList(list)
  local out = {}
  if type(list) ~= "table" then
    return out
  end
  for i = 1, #list do
    out[i] = list[i]
  end
  return out
end

-- --- Controlled ui_box builders ---

function Kit.uiBox(id, root, extra)
  return merge({
    type = "ui_box",
    id = id or "uiBox",
    root = root,
  }, extra)
end

function Kit.card(child, props)
  local node = merge({ kind = "card" }, props)
  node.child = child
  return node
end

function Kit.col(children, props)
  local node = merge({ kind = "column" }, props)
  node.children = children or {}
  return node
end

function Kit.row(children, props)
  local node = merge({ kind = "row" }, props)
  node.children = children or {}
  return node
end

function Kit.wrap(children, props)
  local node = merge({ kind = "wrap" }, props)
  node.children = children or {}
  return node
end

function Kit.grid(children, props)
  local node = merge({ kind = "grid" }, props)
  node.children = children or {}
  return node
end

function Kit.collapsible(id, summary, child, props)
  local node = merge({
    kind = "collapsible",
    id = id or "section",
    summary = summary,
    child = child,
  }, props)
  return node
end

function Kit.divider(height)
  return { kind = "divider", height = height or 1 }
end

function Kit.spacer(sizeOrPx)
  if type(sizeOrPx) == "number" then
    return { kind = "spacer", px = sizeOrPx }
  end
  return { kind = "spacer", size = sizeOrPx or "sm" }
end

function Kit.text(text, props)
  return merge({ kind = "text", text = text or "" }, props)
end

function Kit.badge(text, props)
  return merge({ kind = "badge", text = text or "" }, props)
end

function Kit.dot(color)
  return { kind = "badge", text = "", dotOnly = true, color = color }
end

function Kit.button(label, onTap, props)
  return merge({ kind = "button", label = label or "", onTap = onTap }, props)
end

function Kit.icon(name, props)
  return merge({ kind = "icon", name = name }, props)
end

function Kit.elementIcon(element, size)
  return { kind = "element_icon", element = element or "", size = size or 16 }
end

function Kit.petAvatar(raceId, props)
  return merge({ kind = "pet_avatar", raceId = raceId or 0 }, props)
end

function Kit.itemCell(rewards)
  return { kind = "item_cell", rewards = rewards or {} }
end

function Kit.progress(value, max, props)
  return merge({ kind = "progress", value = value or 0, max = max or 1 }, props)
end

function Kit.canvas(scene)
  return { kind = "canvas", scene = scene }
end

-- --- Declarative canvas_scene helpers ---

function Kit.canvasScene(id, width, height, primitives, regions, extra)
  return merge({
    type = "canvas_scene",
    id = id or "scene",
    width = width or 320,
    height = height or 200,
    primitives = primitives or {},
    regions = regions or {},
  }, extra)
end

function Kit.regularPolygonPoints(cx, cy, radius, sides, startAngleRad)
  local pts = {}
  local start = startAngleRad or 0
  for i = 0, sides - 1 do
    local angle = start + (2 * math.pi * i) / sides
    pts[#pts + 1] = {
      cx + radius * math.cos(angle),
      cy + radius * math.sin(angle),
    }
  end
  return pts
end

function Kit.flatHexPoints(cx, cy, radius)
  return Kit.regularPolygonPoints(cx, cy, radius, 6, 0)
end

function Kit.cubeToFlatHexPixel(q, r, radius, gap)
  local s = -q - r
  local g = gap or 0
  local scale = (SQRT3 * radius + g) / (SQRT3 * radius)
  local x = -s * 1.5 * radius * scale
  local y = -(q + s * 0.5) * SQRT3 * radius * scale
  return x, y
end

-- --- High-level Template 1: Hex honeycomb + collapsible polyhex piece tray ---

local DEFAULT_PIECE_COLORS = { "#ff0000", "#ff00ff", "#ffff02", "#0003ff" }

local function buildMiniPolyhexCanvas(piece, color)
  local nodes = (piece.shape and #piece.shape > 0)
    and piece.shape
    or { { dq = 0, dr = 0, element = "" } }
  local r = 9.0
  local gap = 1.6
  local centers = {}
  local minX, maxX, minY, maxY = 1e9, -1e9, 1e9, -1e9
  for i, node in ipairs(nodes) do
    local cx, cy = Kit.cubeToFlatHexPixel(node.dq or 0, node.dr or 0, r, gap)
    centers[i] = { x = cx, y = cy, element = node.element or "" }
    if cx - r < minX then minX = cx - r end
    if cx + r > maxX then maxX = cx + r end
    if cy - SQRT3 * r / 2 < minY then minY = cy - SQRT3 * r / 2 end
    if cy + SQRT3 * r / 2 > maxY then maxY = cy + SQRT3 * r / 2 end
  end
  local rawW = math.max(1.0, maxX - minX)
  local rawH = math.max(1.0, maxY - minY)
  local boxSize = 42.0
  local fit = math.min((boxSize - 4.0) / rawW, (boxSize - 4.0) / rawH)
  local drawR = r * fit
  local ox = (boxSize - rawW * fit) / 2.0 - minX * fit
  local oy = (boxSize - rawH * fit) / 2.0 - minY * fit

  local prims = {}
  for _, c in ipairs(centers) do
    local px = c.x * fit + ox
    local py = c.y * fit + oy
    prims[#prims + 1] = {
      kind = "polygon",
      points = Kit.flatHexPoints(px, py, drawR),
      fill = color,
      fillOpacity = 0.22,
      stroke = color,
      strokeWidth = 1.4,
    }
  end
  for _, c in ipairs(centers) do
    if c.element ~= "" then
      prims[#prims + 1] = {
        kind = "element_icon",
        x = c.x * fit + ox,
        y = c.y * fit + oy,
        size = 11.5,
        element = c.element,
      }
    end
  end
  return Kit.canvasScene("mini_piece_" .. tostring(piece.id), boxSize, boxSize, prims, {}, {
    maxDisplayWidth = boxSize,
  })
end

function Kit.hexPieceBoard(spec)
  local boardId = spec.id or "hexBoard"
  local cells = spec.cells or {}
  local pieces = spec.pieces or {}
  local locked = spec.locked == true
  local activePieceId = spec.activePieceId
  local selectCellActionId = spec.selectCellActionId or "selectStage"
  local selectPieceActionId = spec.selectPieceActionId or "selectHexPiece"
  local cancelPieceActionId = spec.cancelPieceActionId or "cancelHexPiece"
  local placeActionId = spec.placeActionId or "placePiece"

  local pieceById = {}
  local pieceColorById = {}
  local usedPieces = 0
  local allHavePlacements = #pieces > 0
  for i, p in ipairs(pieces) do
    local pid = p.id
    pieceById[pid] = p
    local color = (type(p.color) == "string" and p.color ~= "")
      and p.color
      or DEFAULT_PIECE_COLORS[((i - 1) % #DEFAULT_PIECE_COLORS) + 1]
    pieceColorById[pid] = color
    if p.placedAnchor and p.placedAnchor > 0 then
      usedPieces = usedPieces + 1
    end
    if not p.placements or #p.placements == 0 then
      allHavePlacements = false
    end
  end

  local activePiece = (not locked and activePieceId ~= nil) and pieceById[activePieceId] or nil
  local activeColor = activePiece and pieceColorById[activePiece.id] or "primary"
  if activePiece and (activePiece.enabled == false or not activePiece.placements or #activePiece.placements == 0) then
    activePiece = nil
  end

  local activeValidByAnchor = {}
  if activePiece then
    for _, opt in ipairs(activePiece.placements or {}) do
      activeValidByAnchor[opt.anchorId] = opt
    end
  end

  -- Precompute coverage lifted without activePiece.
  local liftedElems = {}
  local liftedColors = {}
  if allHavePlacements and activePiece then
    for _, p in ipairs(pieces) do
      if p.id ~= activePiece.id and p.placedAnchor and p.placedAnchor > 0 then
        for _, opt in ipairs(p.placements or {}) do
          if opt.anchorId == p.placedAnchor then
            local pColor = pieceColorById[p.id]
            for idx, sid in ipairs(opt.stageIds or {}) do
              liftedElems[sid] = liftedElems[sid] or {}
              local elem = opt.elements and opt.elements[idx] or ""
              if elem ~= "" and not contains(liftedElems[sid], elem) then
                liftedElems[sid][#liftedElems[sid] + 1] = elem
              end
              liftedColors[sid] = liftedColors[sid] or {}
              liftedColors[sid][#liftedColors[sid] + 1] = pColor
            end
            break
          end
        end
      end
    end
  end

  local coveredCount = 0
  for _, c in ipairs(cells) do
    if c.covered then
      coveredCount = coveredCount + 1
    end
  end
  local boardReady = #cells > 0 and #pieces > 0 and coveredCount == #cells and usedPieces == #pieces

  -- Hex board logical coordinates (flat-top rotated 90 deg, matches OriginKunWuLevelView).
  local R = 44.0
  local gap = 6.0
  local hexH = SQRT3 * R
  local rawCenters = {}
  local minX, maxX, minY, maxY = 1e9, -1e9, 1e9, -1e9
  for _, c in ipairs(cells) do
    local cx, cy = Kit.cubeToFlatHexPixel(c.q or 0, c.r or 0, R, gap)
    rawCenters[c.id] = { x = cx, y = cy }
    if cx - R < minX then minX = cx - R end
    if cx + R > maxX then maxX = cx + R end
    if cy - hexH / 2 < minY then minY = cy - hexH / 2 end
    if cy + hexH / 2 > maxY then maxY = cy + hexH / 2 end
  end
  if #cells == 0 then
    minX, maxX, minY, maxY = 0, 200, 0, 120
  end
  local pad = 8.0
  local boardW = (maxX - minX) + pad * 2
  local boardH = (maxY - minY) + pad * 2
  local cellCenter = {}
  local cellPts = {}
  for _, c in ipairs(cells) do
    local rc = rawCenters[c.id]
    local px = rc.x - minX + pad
    local py = rc.y - minY + pad
    cellCenter[c.id] = { x = px, y = py }
    cellPts[c.id] = Kit.flatHexPoints(px, py, R - 0.8)
  end

  local dragTagPrefix = "hex_piece_" .. tostring(boardId) .. "_"
  local prims = {}
  local regions = {}

  for _, c in ipairs(cells) do
    local cid = c.id
    local numId = math.tointeger(cid) or math.tointeger(tonumber(cid)) or cid
    local center = cellCenter[cid]
    local pts = cellPts[cid]
    local isValidAnchor = activeValidByAnchor[numId] ~= nil or activeValidByAnchor[cid] ~= nil

    local dispElems
    local dispColors
    if allHavePlacements and activePiece then
      dispElems = liftedElems[numId] or liftedElems[cid] or {}
      dispColors = liftedColors[numId] or liftedColors[cid] or {}
    else
      dispElems = c.elements or {}
      dispColors = c.pieceColors or {}
    end
    local effectiveCovered = (#dispElems > 0) or (#dispColors > 0) or (not activePiece and c.covered == true)

    local fillToken = "surfaceSoft"
    local fillAlpha = effectiveCovered and 1.0 or 0.55
    local strokeToken = effectiveCovered and "line" or "muted"
    local strokeAlpha = effectiveCovered and 1.0 or 0.42
    local strokeW = 1.2
    local dashed = (not effectiveCovered) and (not isValidAnchor) and (not c.selected)
    if c.selected then
      fillToken = "selected"
      fillAlpha = 1.0
      strokeToken = "primary"
      strokeAlpha = 1.0
      strokeW = 2.2
    elseif c.passed then
      fillToken = "successSoft"
      fillAlpha = 0.72
    end

    prims[#prims + 1] = {
      kind = "polygon",
      points = pts,
      fill = fillToken,
      fillOpacity = fillAlpha,
      stroke = strokeToken,
      strokeOpacity = strokeAlpha,
      strokeWidth = strokeW,
      dashed = dashed,
    }

    -- Clipped bottom piece color bars.
    if #dispColors > 0 then
      local barChildren = {}
      local count = #dispColors
      local leftX = center.x - R
      local segW = (R * 2) / count
      local barTop = center.y + hexH / 2 - 5.5
      for bi, bColor in ipairs(dispColors) do
        barChildren[#barChildren + 1] = {
          kind = "rect",
          x = leftX + segW * (bi - 1),
          y = barTop,
          w = segW + 0.6,
          h = 5.5,
          fill = bColor,
        }
      end
      prims[#prims + 1] = {
        kind = "group",
        clipPoints = pts,
        children = barChildren,
      }
    end

    -- Top row: cell label + optional check/lock icon.
    local labelText = tostring(c.label or cid)
    local hasStatusIcon = c.passed or ((not effectiveCovered) and (not isValidAnchor))
    local labelX = hasStatusIcon and (center.x - 6) or center.x
    prims[#prims + 1] = {
      kind = "text",
      x = labelX,
      y = center.y - 11,
      text = labelText,
      fontSize = 16,
      fontWeight = "bold",
      color = c.selected and "primary" or (effectiveCovered and "ink" or "muted"),
    }
    if c.passed then
      prims[#prims + 1] = {
        kind = "icon",
        x = center.x + 11,
        y = center.y - 11,
        size = 13,
        name = "check",
        color = "success",
      }
    elseif (not effectiveCovered) and (not isValidAnchor) then
      prims[#prims + 1] = {
        kind = "icon",
        x = center.x + 11,
        y = center.y - 11,
        size = 12,
        name = "lock",
        color = "muted",
      }
    end

    -- Lower row: "可放" badge, element icons, or "未覆盖".
    if isValidAnchor then
      prims[#prims + 1] = {
        kind = "badge",
        x = center.x,
        y = center.y + 12,
        text = "可放",
        fill = activeColor,
        fillOpacity = 0.16,
        color = activeColor,
        fontSize = 10,
        paddingH = 5,
        paddingV = 1.5,
        radius = 4,
      }
    elseif #dispElems > 0 then
      local shown = math.min(#dispElems, 5)
      local iconSize = shown >= 4 and 13.5 or 16.0
      local spacing = iconSize + 2.5
      local startX = center.x - ((shown - 1) * spacing) / 2
      for ei = 1, shown do
        prims[#prims + 1] = {
          kind = "element_icon",
          x = startX + (ei - 1) * spacing,
          y = center.y + 12,
          size = iconSize,
          element = dispElems[ei],
        }
      end
    else
      prims[#prims + 1] = {
        kind = "text",
        x = center.x,
        y = center.y + 12,
        text = "未覆盖",
        fontSize = 10,
        color = "muted",
      }
    end

    -- Hover preview primitives keyed by each piece's drag tag.
    local acceptTags = {}
    local hoverByDrag = {}
    if not locked then
      for _, p in ipairs(pieces) do
        if p.enabled ~= false then
          for _, opt in ipairs(p.placements or {}) do
            if opt.anchorId == numId or opt.anchorId == cid then
              local tag = dragTagPrefix .. tostring(p.id)
              local pColor = pieceColorById[p.id]
              acceptTags[#acceptTags + 1] = tag
              local hoverList = {}
              for idx, targetSid in ipairs(opt.stageIds or {}) do
                local tPts = cellPts[targetSid] or cellPts[tostring(targetSid)]
                local tCenter = cellCenter[targetSid] or cellCenter[tostring(targetSid)]
                if tPts then
                  hoverList[#hoverList + 1] = {
                    kind = "polygon",
                    points = tPts,
                    fill = pColor,
                    fillOpacity = 0.22,
                    stroke = pColor,
                    strokeWidth = 2.5,
                  }
                end
                local elem = opt.elements and opt.elements[idx] or ""
                if tCenter and elem ~= "" then
                  hoverList[#hoverList + 1] = {
                    kind = "element_icon",
                    x = tCenter.x,
                    y = tCenter.y + 24,
                    size = 11.5,
                    element = elem,
                  }
                end
              end
              hoverByDrag[tag] = hoverList
              break
            end
          end
        end
      end
    end

    local pulsePrims = {}
    if isValidAnchor then
      pulsePrims[#pulsePrims + 1] = {
        kind = "polygon",
        points = pts,
        stroke = activeColor,
        strokeWidth = 2.3,
      }
    end

    local onTap
    if activePiece and isValidAnchor then
      onTap = {
        actionId = placeActionId,
        payload = { pieceId = activePiece.id, setStageId = numId, id = numId },
      }
    else
      onTap = {
        actionId = selectCellActionId,
        payload = { id = numId },
      }
    end

    local statusDesc = c.passed and "已通关"
      or (effectiveCovered and table.concat(dispElems, "、") or "未覆盖")
    local regionLabel = "第 " .. labelText .. " 关，" .. statusDesc
      .. (isValidAnchor and ("，可放置" .. tostring(activePiece.name)) or "")

    regions[#regions + 1] = {
      id = "cell_" .. tostring(cid),
      testKey = "lua-stage-" .. tostring(cid),
      points = pts,
      label = regionLabel,
      selected = c.selected == true,
      enabled = true,
      pulse = isValidAnchor,
      pulsePrimitives = pulsePrims,
      onTap = onTap,
      acceptDrag = acceptTags,
      dropActionId = (#acceptTags > 0) and placeActionId or nil,
      dropPayload = { setStageId = numId, id = numId },
      hoverByDrag = hoverByDrag,
    }
  end

  local statusBadgeText = locked and "已锁定"
    or (boardReady and "已就绪"
      or ("碎片 " .. usedPieces .. "/" .. #pieces .. " · 覆盖 " .. coveredCount .. "/" .. #cells))
  local statusBadgeTone = boardReady and "success" or "neutral"

  local headerRow = Kit.wrap({
    Kit.text(spec.title or "六边形棋盘", { style = "title" }),
    Kit.badge(statusBadgeText, { tone = statusBadgeTone }),
  }, { align = "between", gap = "sm" })

  local boardCanvas = Kit.canvas(Kit.canvasScene(boardId .. "_canvas", boardW, boardH, prims, regions, {
    maxDisplayWidth = 340,
  }))

  local summaryChildren = {}
  for _, p in ipairs(pieces) do
    local placed = p.placedAnchor and p.placedAnchor > 0
    summaryChildren[#summaryChildren + 1] = Kit.dot(placed and pieceColorById[p.id] or "line")
  end
  local summaryText = locked
    and (spec.lockedReason or ("已锁定 · 碎片 " .. usedPieces .. "/" .. #pieces))
    or (boardReady
      and ("碎片已放齐 · 覆盖 " .. coveredCount .. "/" .. #cells)
      or ("碎片 " .. usedPieces .. "/" .. #pieces .. " · 覆盖 " .. coveredCount .. "/" .. #cells))
  summaryChildren[#summaryChildren + 1] = Kit.spacer(2)
  summaryChildren[#summaryChildren + 1] = Kit.text(summaryText, { style = "body", weight = "medium" })
  local summaryNode = Kit.wrap(summaryChildren, { gap = "xs", crossAlign = "center" })

  local pieceCards = {}
  for _, p in ipairs(pieces) do
    local pColor = pieceColorById[p.id]
    local isSelected = activePiece ~= nil and activePiece.id == p.id
    local editable = (not locked) and p.enabled ~= false and p.placements ~= nil and #p.placements > 0
    local anchorLabel
    if p.placedAnchor and p.placedAnchor > 0 then
      anchorLabel = "已放 " .. tostring(p.placedAnchor)
    elseif p.placements and #p.placements == 1 then
      anchorLabel = "仅可放 " .. tostring(p.placements[1].anchorId)
    else
      anchorLabel = "未放"
    end
    local onTap
    if editable then
      if isSelected then
        onTap = { actionId = cancelPieceActionId, payload = { pieceId = p.id } }
      else
        onTap = { actionId = selectPieceActionId, payload = { pieceId = p.id } }
      end
    end
    local dragSpec
    if editable then
      dragSpec = {
        tag = dragTagPrefix .. tostring(p.id),
        payload = { pieceId = p.id },
        label = p.name,
        color = pColor,
      }
    end
    pieceCards[#pieceCards + 1] = Kit.card(
      Kit.row({
        Kit.canvas(buildMiniPolyhexCanvas(p, pColor)),
        Kit.col({
          Kit.text(p.name or ("碎片" .. tostring(p.id)), {
            style = "subtitle",
            color = (editable or (p.placedAnchor and p.placedAnchor > 0)) and "ink" or "muted",
            maxLines = 1,
          }),
          Kit.text(anchorLabel, {
            style = "caption",
            color = (p.placedAnchor and p.placedAnchor > 0) and pColor or "muted",
            weight = "semibold",
            maxLines = 1,
          }),
        }, { gap = "none", flex = 1 }),
      }, { gap = "sm" }),
      {
        tone = "soft",
        fill = isSelected and pColor or nil,
        fillOpacity = isSelected and 0.14 or nil,
        borderColor = isSelected and pColor or ((p.placedAnchor and p.placedAnchor > 0) and pColor or nil),
        borderOpacity = isSelected and 1.0 or ((p.placedAnchor and p.placedAnchor > 0) and 0.48 or nil),
        borderWidth = isSelected and 1.8 or 1.0,
        padding = "sm",
        radius = "lg",
        minHeight = 56,
        selected = isSelected,
        enabled = editable,
        semanticsLabel = tostring(p.name) .. "，" .. anchorLabel,
        testKey = "hex-piece-" .. tostring(p.id),
        onTap = onTap,
        drag = dragSpec,
      }
    )
  end

  local trayHint = activePiece
    and ("点击或拖入「可放」格位放置" .. tostring(activePiece.name))
    or (locked and (spec.lockedReason or "布局已锁定，重置后可重新摆放") or "点击或长按拖动碎片至棋盘")
  local headerChildren = {
    Kit.text(trayHint, {
      style = "caption",
      color = activePiece and "primary" or "muted",
      weight = activePiece and "semibold" or "normal",
    }),
  }
  if activePiece then
    headerChildren[#headerChildren + 1] = Kit.button("取消", {
      actionId = cancelPieceActionId,
      payload = {},
    }, { variant = "text", compact = true })
  end

  local tray = Kit.collapsible(
    boardId .. "_tray",
    summaryNode,
    Kit.grid(pieceCards, { columns = 2, minColumnWidth = 132, adaptToTextScale = true, gap = "sm" }),
    {
      autoCollapse = locked or boardReady,
      expandLabel = locked and "展开查看" or "展开调整",
      collapseLabel = "收起",
      showCollapseButton = locked or boardReady,
      collapsedTestKey = "hex-tray-collapsed",
      header = Kit.wrap(headerChildren, { gap = "xs" }),
    }
  )

  local bodyChildren = { headerRow, boardCanvas }
  if #pieces > 0 then
    bodyChildren[#bodyChildren + 1] = Kit.divider(1)
    bodyChildren[#bodyChildren + 1] = tray
  end

  return Kit.uiBox(
    boardId,
    Kit.card(Kit.col(bodyChildren, { gap = "sm" }), {
      tone = "surface",
      padding = "md",
      radius = "xl",
    }),
    {
      slot = spec.slot or "navigation",
      suppressStages = spec.suppressStages ~= false,
    }
  )
end

-- --- High-level Template 2: Directed route topology graph ---

function Kit.routeGraph(spec)
  local id = spec.id or "routeGraph"
  local w = spec.width or 320
  local h = spec.height or 160
  local nodes = spec.nodes or {}
  local edges = spec.edges or {}
  local nodeR = spec.nodeRadius or 22

  local byId = {}
  for _, n in ipairs(nodes) do
    byId[n.id] = n
  end

  local prims = {}
  for _, e in ipairs(edges) do
    local a = byId[e.from]
    local b = byId[e.to]
    if a and b then
      local dx = b.x - a.x
      local dy = b.y - a.y
      local dist = math.sqrt(dx * dx + dy * dy)
      if dist > nodeR * 2 then
        local ux, uy = dx / dist, dy / dist
        prims[#prims + 1] = {
          kind = "line",
          x1 = a.x + ux * (nodeR + 2),
          y1 = a.y + uy * (nodeR + 2),
          x2 = b.x - ux * (nodeR + 3),
          y2 = b.y - uy * (nodeR + 3),
          stroke = e.active and "primary" or "muted",
          strokeOpacity = e.active and 1.0 or 0.55,
          strokeWidth = e.active and 2.2 or 1.4,
          dashed = e.dashed == true,
          arrowEnd = true,
          arrowSize = 7,
        }
      end
    end
  end

  local regions = {}
  for _, n in ipairs(nodes) do
    local selected = n.selected == true
    local status = n.status or "normal"
    local fill = selected and "selected"
      or (status == "passed" and "successSoft" or "surfaceSoft")
    local stroke = selected and "primary"
      or (status == "passed" and "success" or (status == "locked" and "muted" or "line"))
    prims[#prims + 1] = {
      kind = "circle",
      cx = n.x,
      cy = n.y,
      r = nodeR,
      fill = fill,
      stroke = stroke,
      strokeWidth = selected and 2.2 or 1.4,
      dashed = status == "locked",
    }
    prims[#prims + 1] = {
      kind = "text",
      x = n.x,
      y = n.subtitle and (n.y - 5) or n.y,
      text = tostring(n.label or n.id),
      fontSize = 12,
      fontWeight = "bold",
      color = selected and "primary" or (status == "locked" and "muted" or "ink"),
    }
    if n.subtitle then
      prims[#prims + 1] = {
        kind = "text",
        x = n.x,
        y = n.y + 8,
        text = tostring(n.subtitle),
        fontSize = 9.5,
        color = "muted",
      }
    end
    regions[#regions + 1] = {
      id = "node_" .. tostring(n.id),
      testKey = n.testKey or ("route-node-" .. tostring(n.id)),
      points = Kit.regularPolygonPoints(n.x, n.y, nodeR, 12, 0),
      label = tostring(n.label or n.id),
      selected = selected,
      enabled = n.enabled ~= false,
      onTap = n.actionId and { actionId = n.actionId, payload = n.payload or { id = n.id } } or nil,
    }
  end

  return Kit.canvasScene(id, w, h, prims, regions, {
    title = spec.title,
    slot = spec.slot or "inline",
    suppressStages = spec.suppressStages == true,
    maxDisplayWidth = spec.maxDisplayWidth or w,
  })
end

-- --- High-level Template 3: Circular sector wheel ---

function Kit.dialWheel(spec)
  local id = spec.id or "dialWheel"
  local size = spec.size or 220
  local sectors = spec.sectors or {}
  local cx, cy = size / 2, size / 2
  local r = spec.radius or (size * 0.43)
  local count = math.max(1, #sectors)
  local sweepDeg = 360.0 / count
  local prims = {}
  local regions = {}

  for i, sec in ipairs(sectors) do
    local startDeg = -90.0 + (i - 1) * sweepDeg
    local midRad = (startDeg + sweepDeg / 2.0) * math.pi / 180.0
    local selected = sec.selected == true
    local fill = selected and "selected" or (sec.color or "surfaceSoft")
    prims[#prims + 1] = {
      kind = "arc",
      cx = cx,
      cy = cy,
      r = r,
      startDeg = startDeg,
      sweepDeg = sweepDeg,
      closeCenter = true,
      fill = fill,
      fillOpacity = selected and 1.0 or (sec.color and 0.25 or 1.0),
      stroke = selected and "primary" or "line",
      strokeWidth = selected and 2.2 or 1.2,
    }
    local lx = cx + math.cos(midRad) * (r * 0.62)
    local ly = cy + math.sin(midRad) * (r * 0.62)
    if sec.element and sec.element ~= "" then
      prims[#prims + 1] = {
        kind = "element_icon",
        x = lx,
        y = ly - 7,
        size = 15,
        element = sec.element,
      }
      prims[#prims + 1] = {
        kind = "text",
        x = lx,
        y = ly + 9,
        text = tostring(sec.label or sec.id),
        fontSize = 10.5,
        fontWeight = "semibold",
        color = selected and "primary" or "ink",
      }
    else
      prims[#prims + 1] = {
        kind = "text",
        x = lx,
        y = ly,
        text = tostring(sec.label or sec.id),
        fontSize = 11.5,
        fontWeight = "semibold",
        color = selected and "primary" or "ink",
      }
    end

    local hitPts = { { cx, cy } }
    local steps = 6
    for s = 0, steps do
      local ang = (startDeg + (sweepDeg * s) / steps) * math.pi / 180.0
      hitPts[#hitPts + 1] = { cx + math.cos(ang) * r, cy + math.sin(ang) * r }
    end
    regions[#regions + 1] = {
      id = "sector_" .. tostring(sec.id or i),
      testKey = sec.testKey or ("dial-sector-" .. tostring(sec.id or i)),
      points = hitPts,
      label = tostring(sec.label or sec.id or i),
      selected = selected,
      enabled = sec.enabled ~= false,
      onTap = sec.actionId and { actionId = sec.actionId, payload = sec.payload or { id = sec.id } } or nil,
    }
  end

  if spec.centerLabel then
    prims[#prims + 1] = {
      kind = "circle",
      cx = cx,
      cy = cy,
      r = r * 0.24,
      fill = "surface",
      stroke = "line",
      strokeWidth = 1.4,
    }
    prims[#prims + 1] = {
      kind = "text",
      x = cx,
      y = cy,
      text = tostring(spec.centerLabel),
      fontSize = 11.5,
      fontWeight = "bold",
      color = "ink",
    }
  end

  return Kit.canvasScene(id, size, size, prims, regions, {
    title = spec.title,
    slot = spec.slot or "inline",
    suppressStages = spec.suppressStages == true,
    maxDisplayWidth = spec.maxDisplayWidth or size,
  })
end

-- 分包共用的关卡、阵容与战果组件。配置表在同一 VM 内只解析一次，
-- 账号进度留在宿主传入的 state 中，避免刷新或战斗回滚后读取旧数据。
local Trial = {}
Kit.trial = Trial
local ui, fx = aoqi.ui, aoqi.fx

function Trial.get(rows, id)
  if rows then return rows[tostring(id)] or rows[id] end
end

function Trial.index(list, field)
  local byId = {}
  for _, row in ipairs(list or {}) do
    byId[tostring(row[field])] = row
  end
  return byId
end

function Trial.list(rows, field)
  return aoqi.util.sortedRows(rows, field or "stageId")
end

function Trial.addLocks(locked, ids)
  for _, id in ipairs(ids or {}) do locked[tostring(id)] = true end
end

function Trial.check(formation, locked, reason)
  if reason then return { status = "blocked", message = reason } end
  if not formation or not formation.seats or #formation.seats == 0 then
    return { status = "blocked", message = "请先选择出战阵容。" }
  end
  if locked then
    for _, seat in ipairs(formation.seats) do
      if locked[tostring(seat.raceId)] then
        return { status = "blocked", message = (seat.name or "上阵精灵") .. "已被封印，请更换。" }
      end
    end
  end
  return { status = "ok" }
end

function Trial.rule(tables, key, fallback, title)
  local row = (tables.rules or {})[key]
  local body = row and row.rules
  if not body or body == "" then body = fallback end
  if not body or body == "" then return nil end
  return { title = title or (row and row.title) or "挑战规则", body = body }
end

function Trial.reward(id, title, prize, claimed, subtitle)
  return {
    id = id, title = title, subtitle = subtitle,
    rewards = aoqi.util.parseRewards(prize),
    status = claimed and "claimed" or "locked",
  }
end

function Trial.reset(label, action, prompt, enabled, payload)
  return ui.secondaryAction(label, action, {
    enabled = enabled, danger = true, icon = "reset",
    confirmTitle = label, confirmMessage = prompt, payload = payload,
  })
end

function Trial.navigation(stages, selected, status, tabs)
  local nav = tabs or {}
  nav.selectedStageId, nav.selectStageActionId = selected, "selectStage"
  nav.stages = {}
  for i, row in ipairs(stages) do
    local id = row.stageId
    local flag, badge, label = status(row)
    nav.stages[i] = {
      id = id, label = label or ("第 " .. id .. " 关"), shortLabel = tostring(id),
      status = flag or (id == selected and "current" or "normal"), badge = badge,
    }
  end
  return nav
end

-- 所有关卡都沿用宿主的敌阵查表、布阵预检、礼盒与战后确认入口。
function Trial.page(spec)
  local check = spec.check
  local constraints = spec.constraints or {}
  local enemy = spec.enemy
  local battle = spec.battle or {}
  if spec.locked then constraints.sealedRaceIds = aoqi.util.toIntList(spec.locked) end
  if spec.master and spec.master.formCondition and spec.master.formCondition > 0 then
    constraints.validatorId = spec.master.formCondition
  end
  local primary = spec.primary or ui.primaryAction(battle.label or "开始挑战", battle.action or "fight", {
    enabled = check.status ~= "blocked", disabledReason = check.message,
  })
  local farm = spec.farm or {}
  farm.enabled = not spec.primary and not spec.pending and check.status == "ok" and farm.enabled ~= false
  return {
    schemaVersion = 1, header = spec.header, navigation = spec.navigation,
    stagePanel = spec.panel or {}, enemyView = enemy,
    playerFormation = {
      constraints = constraints, precheck = check, restrictionNote = spec.note,
      supportPets = spec.supportPets, assignSupportActionId = spec.assignSupportActionId,
    },
    footer = {
      primaryAction = primary, pendingDecision = spec.pending,
      secondaryActions = spec.actions or {}, farmPolicy = farm,
    },
  }
end

function Trial.empty()
  return {
    schemaVersion = 1, header = {}, navigation = { stageLayout = "none" },
    stagePanel = { ui.bannerAlert("当前资源中没有该挑战配置。", "warning") },
    enemyView = { visible = false }, playerFormation = { mode = "hidden" }, footer = {},
  }
end

function Trial.battle(id, route, request, resultRoute)
  return fx.battle(id, route, request, resultRoute, { injectSimpleFormField = "form" })
end

function Trial.match(s, args, ctx, route, extra)
  local p = args.payload
  if args.route ~= route or p[ctx.activityIdField or "activityId"] ~= ctx.activityId
    or p.stageId ~= args.stageId then
    return s, { matched = false }
  end
  for k, v in pairs(extra or {}) do
    if p[k] ~= v then return s, { matched = false } end
  end
  return s, { matched = true, outcome = p }
end

function Trial.result(s, args, win, pass, metrics, title, unconfirmed)
  local p = args.outcome
  if p.retreated or p.pushMissing then
    s.pending = nil
    return s, {
      stageId = args.stageId, isWin = false, isPass = false,
      title = p.retreated and "已撤退" or "未收到挑战结果，请核对进度",
    }
  end
  return s, {
    stageId = args.stageId, isWin = win == true, isPass = pass == true,
    title = title or (pass and "挑战成功" or "挑战未通过"),
    metrics = metrics, changeSetId = p.changeSetId, hasPendingDecision = s.pending ~= nil,
    unconfirmed = unconfirmed == true or (s.interrupted == true and win == true and not pass and not s.pending),
  }
end

function Trial.ack(s, args, valid)
  local req, ack = args.effect.request, args.ack
  if valid and ack.activityId == req.activityId then
    return s, { ok = true }
  end
  return s, { ok = false, message = "挑战回执与本次操作不符，请刷新核对。" }
end

function Trial.floors(rows, selected, describe)
  local tabs = {}
  for i, row in ipairs(rows) do
    local id = row.phaseId or row.floorId
    local label, status = describe(row)
    tabs[i] = { id = id, label = label or ("第 " .. id .. " 层"), status = status }
  end
  return { floors = tabs, selectedFloorId = selected, selectFloorActionId = "selectFloor" }
end

function Trial.firstOpen(stages, saved)
  for _, row in ipairs(stages) do
    if not Trial.get(saved, row.stageId) then return row.stageId end
  end
  return stages[1].stageId
end

function Trial.modes(selected, first, second)
  return {
    modes = { { id = 1, label = first }, { id = 2, label = second } },
    selectedModeId = selected, selectModeActionId = "selectMode",
  }
end

function Trial.claim(id, title, prize, claimed, ready, subtitle)
  local reward = Trial.reward(id, title, prize, claimed, subtitle)
  if not claimed and ready then
    reward.status = "claimable"
    reward.claimActionId = "claim"
    reward.claimPayload = { id = id }
  end
  return reward
end

-- 可选助战跟随当前阵型，临时替换出战位置，不改布阵草稿。
function Trial.supportOptions(s, formation, guest)
  local options = { { id = 0, label = "不上阵" } }
  local selected = 0
  if formation then
    for _, pos in ipairs(formation.validPositions or {}) do
      options[#options + 1] = { id = pos, label = pos .. " 号位" }
      if s.supportForm == formation.formId and s.supportPos == pos then selected = pos end
    end
  end
  local picker = ui.dropdownRow("support", guest.creepsName, options, selected, "support")
  local assigned = selected > 0 and { {
    guestId = guest.creepsId, name = guest.creepsName, position = selected,
  } } or nil
  return picker, assigned
end

function Trial.selectSupport(s, args)
  local form = args.formation
  local pos = args.payload.id
  if form and (pos == 0 or contains(form.validPositions, pos)) then
    s.supportForm, s.supportPos = form.formId, pos
  end
end

function Trial.supportCheck(s, form, guest)
  if form and s.supportForm == form.formId and contains(form.validPositions, s.supportPos) then
    for _, seat in ipairs(form.seats or {}) do
      if seat.seat ~= s.supportPos and seat.raceId == guest.raceId then
        return { status = "blocked", message = "助战与阵容中已有精灵同种，请更换站位。" }
      end
    end
    return { status = "ok" }
  end
  return Trial.check(form)
end

-- 原表日期使用北京时间；沙箱不开放 os.time。
function Trial.timeMs(text)
  if text == nil or text == "" or type(text) == "userdata" then return nil end
  local y, m, d, h, mi, sec = text:match("^(%d+)%-(%d+)%-(%d+)[T ](%d+):(%d+):(%d+)")
  assert(y, "无效的活动时间 " .. tostring(text))
  y, m = tonumber(y), tonumber(m)
  if m <= 2 then y, m = y - 1, m + 12 end
  local days = 365 * y + y // 4 - y // 100 + y // 400 + (153 * (m - 3) + 2) // 5 + d - 719469
  return (((days * 24 + h - 8) * 60 + mi) * 60 + sec) * 1000
end

function Trial.stopOnPass(s, args)
  return s, { stopGoalMet = s.interrupted == true or args.result.isPass == true }
end

-- 与宿主 activityGameResultKey 保持一致。各玩法只传本局协议规定的结果字段。
function Trial.gameResultKey(client, server, values)
  local key = 0
  for _, value in ipairs(values) do
    if value % 2 == 0 then
      key = key + ((server ~ client) + value) * 5381
    else
      key = key + (client + value) * 31
    end
  end
  return key
end

local trialElements = { ["草"] = 1, ["水"] = 2, ["火"] = 3, ["光"] = 4, ["暗"] = 5, ["空"] = 6, ["创"] = 7, ["源"] = 8 }

function Trial.allCondition(t, id)
  if not id or id == 0 then return end
  local row = Trial.get(t.formation_validator, id)
  local n = row.validator:match("^All%$(%d+)$")
  local group = Trial.get(t.formation_all_validator, n)
  local tests = {}
  for kind, value in group.validator:gmatch("(%a+)%$([^&|]+)") do
    if kind == "Race" then
      local race = tonumber(value)
      tests[#tests + 1] = function(p) return p.raceId == race end
    elseif kind == "RaceType" then
      local element = assert(trialElements[value], "未知试炼属性")
      tests[#tests + 1] = function(p) return p.baseElementId == element end
    elseif kind == "Job" then
      tests[#tests + 1] = function(p) return aoqi.util.has(p.jobs, value) end
    elseif kind == "Signs" then
      tests[#tests + 1] = function(p) return aoqi.util.has(p.signs, value) end
    elseif kind == "Gender" then
      local gender = tonumber(value)
      tests[#tests + 1] = function(p) return p.genderId == gender end
    else
      error("尚未支持的试炼条件 " .. group.validator)
    end
  end
  local all = group.count == 0 and group.compareType == "小于等于"
  local desc = group.desc or row.desc
  return function(form)
    local count = 0
    for _, seat in ipairs(form.seats) do
      if not all or seat.petId ~= (form.extParams or {}).summonedPetId then
        local ok = false
        for _, match in ipairs(tests) do if match(seat) then ok = true break end end
        if ok then count = count + 1 elseif all then return desc end
      end
    end
    if group.compareType == "等于" and count ~= group.count then return desc end
    if not all and count < group.count then return desc end
  end
end

-- TLCExchangeView 按 118/1 返回的顺序展示商品。计数只来自读回，配置的 0 表示不限购。
-- 两张表按 challengeId 和商品 id 寻址，与 timed_challenge.exchangeId 无关。
function Trial.withTimedExchange(base, options)
  local M = merge(base)
  local shop, offers, tabs
  local route = "timedChallengeExchange"
  local function day(ctx) return (ctx.gameTimeMs + 10800000) // 86400000 end

  local function window(row)
    if row.openTimeType == 1 then
      -- 对应开服第 1 天的 05:00，relativeEndDay 为持续天数。
      local offset = (row.relativeOpenDay - 1) * 86400000
      local finish = offset + row.relativeEndDay * 86400000
      return function(ctx)
        if not ctx.activityStartMs then return false end
        local elapsed = ctx.gameTimeMs - ctx.activityStartMs
        return elapsed >= offset and elapsed < finish
      end, "开服第 " .. row.relativeOpenDay .. " 天起，持续 " .. row.relativeEndDay .. " 天"
    elseif row.openTimeType == 2 then
      local first, last = Trial.timeMs(row.absoluteOpenDay), Trial.timeMs(row.absoluteEndDay)
      return function(ctx) return ctx.gameTimeMs >= first and ctx.gameTimeMs < last end,
        "截至 " .. row.absoluteEndDay:sub(1, 16):gsub("T", " ")
    end
    return function() return true end
  end

  function M.init(ctx)
    local s = base.init(ctx)
    local cfg = Trial.get(ctx.tables.timed_challenge_exchange_open, ctx.activityId)
    shop = nil
    if not cfg then return s end
    shop, offers = { name = cfg.name:gsub("挑战$", "兑换"), desc = cfg.desc }, {}
    shop.open, shop.period = window(cfg)
    tabs = { { id = 1, label = cfg.name:gsub("兑换$", "挑战") }, { id = 2, label = shop.name } }
    for _, row in pairs(ctx.tables.timed_challenge_exchange) do
      if row.challengeId == ctx.activityId then
        local kind, id, amount = row.cost:match("^(%d+):(%d+):(%d+)$")
        local premium = kind == "105" and "钻石" or kind == "204" and "神钻" or nil
        local key = kind .. ":" .. id
        local item = { cfg = row, price = tonumber(amount), currency = key, premium = premium,
          unit = premium or assert(options.costNames[key], "缺少限时兑换材料名称 " .. key),
          rewards = aoqi.util.split(row.gain, "#") }
        item.open, item.period = window(row)
        offers[row.id] = item
      end
    end
    return s
  end

  local function canEnter(s, ctx)
    return shop and not s.pending and shop.open(ctx) and (not options.canOpen or options.canOpen(s, ctx))
  end

  function M.detailRequests(s, info, ctx)
    local requests = base.detailRequests and base.detailRequests(s, info, ctx) or {}
    if not s.timedExchange then return requests end
    return merge(requests, { timedChallengeExchangeInfo = { challengeId = ctx.activityId } })
  end

  local function entry(x, id)
    for _, record in ipairs(x.items) do
      if record.exchangeId == id then return record end
    end
  end

  local function cap(item, r)
    local daily, total = item.cfg.dailyTimes, item.cfg.totalTimes
    return math.max(0, math.min(99, daily > 0 and daily - r.daily or 99, total > 0 and total - r.total or 99))
  end

  function M.onServerInfo(s, info, ctx)
    local x = s.timedExchange
    s = base.onServerInfo(s, info, ctx)
    if not x then return s end
    local reply = info.details and info.details.timedChallengeExchangeInfo
    s.timedExchange, x.items, x.day = x, {}, reply and day(ctx)
    local first, selected
    for _, data in ipairs(reply and reply.infoList or {}) do
      -- 118 把 0 作为有效的商品编号，省略的默认标量按原版 protobuf 的 0 读取。
      local id = data.exchangeId or 0
      local item = offers[id]
      if item then
        local row = { exchangeId = id, daily = data.dailyTimes or 0, total = data.totalTimes or 0 }
        x.items[#x.items + 1] = row
        if item.open(ctx) then
          first = first or row
          if id == x.selected then selected = row end
        end
      end
    end
    local row = selected or first
    x.selected = row and row.exchangeId
    x.count = selected and math.max(1, math.min(x.count, cap(offers[x.selected], row))) or 1
    return s
  end

  local function limits(item, r)
    local daily, total = item.cfg.dailyTimes, item.cfg.totalTimes
    local lines = {}
    if daily > 0 then lines[#lines + 1] = "今日已兑 " .. r.daily .. "/" .. daily end
    if total > 0 then lines[#lines + 1] = "累计已兑 " .. r.total .. "/" .. total end
    if #lines == 0 then lines[1] = "不限购 · 已兑 " .. r.total end
    if item.period then lines[#lines + 1] = item.period end
    return table.concat(lines, "\n")
  end

  local function checkout(x, item, record, panel)
    local max, n = cap(item, record), x.count
    if max == 0 then
      return ui.primaryAction("已达兑换上限", "timedExchangeBuy", { enabled = false, icon = "none" })
    end
    local function step(delta)
      return Kit.button((delta > 0 and "+" or "") .. delta, {
        actionId = "timedExchangeCount", payload = { id = x.selected, delta = delta },
      }, { enabled = delta > 0 and n < max or delta < 0 and n > 1 })
    end
    local sum = item.price * n
    local cost = sum == 0 and "免费" or "花费 " .. sum .. " " .. item.unit .. "，"
    local message = cost .. "兑换「" .. item.cfg.name .. "」" .. n .. " 份"
    panel[#panel + 1] = Kit.wrap({ step(-10), step(-1), Kit.badge(n .. " 份"), step(1), step(10) })
    panel[#panel + 1] = Kit.text(message)
    if not item.premium and sum > 0 then panel[#panel + 1] = Kit.itemCell({ item.currency .. ":" .. sum }) end
    if n > 1 then
      local rewards = {}
      for i, reward in ipairs(item.rewards) do
        -- 精灵等四段奖励的第三段是等级，只有最后一段为数量。
        rewards[i] = reward:gsub("(%d+)$", function(amount) return tostring(tonumber(amount) * n) end)
      end
      panel[#panel + 1] = Kit.text("合计获得", { style = "caption" })
      panel[#panel + 1] = Kit.itemCell(rewards)
    end
    return ui.primaryAction("确认兑换", "timedExchangeBuy", {
      icon = "none", confirmTitle = item.premium and "确认消耗" .. item.premium or shop.name,
      confirmMessage = message .. "？", payload = { id = x.selected, day = x.day, times = n, total = sum,
        cost = item.cfg.cost, bought = record.total, daily = record.daily },
    })
  end

  local function exchangeView(x, ctx)
    local panel, cells, primary = {}, {}
    if not shop.open(ctx) then
      panel[1] = ui.bannerAlert("当前不在兑换开放时间内。", "info")
    elseif x.day ~= day(ctx) or x.order then
      panel[1] = ui.bannerAlert(x.order and "兑换结果待核对，请刷新。" or "请刷新今日兑换次数。", "info")
      primary = ui.primaryAction("刷新兑换", "timedExchangeReload", { icon = "none" })
    else
      local selected
      for _, r in ipairs(x.items) do
        local item = offers[r.exchangeId]
        if item.open(ctx) then
          if x.selected == r.exchangeId then selected = r end
          cells[#cells + 1] = Kit.card(Kit.col({
            Kit.text(item.cfg.name, { weight = "bold" }), Kit.itemCell(item.rewards),
            Kit.text(item.price == 0 and "免费" or item.price .. " " .. item.unit .. " / 份",
              { color = item.premium and "warning" or "ink" }),
            Kit.text(limits(item, r), { style = "caption" }),
          }, { gap = "xs" }), {
            padding = "sm", selected = x.selected == r.exchangeId,
            onTap = { actionId = "timedExchangeSelect", payload = { id = r.exchangeId } },
          })
        end
      end
      if #cells == 0 then
        panel[1] = ui.bannerAlert("当前暂无可兑换的商品。", "info")
      else
        local content = { Kit.grid(cells, { columns = 3, minColumnWidth = 114 }) }
        if selected then primary = checkout(x, offers[x.selected], selected, content) end
        panel[1] = Kit.uiBox("timedExchange", Kit.col(content))
      end
    end
    return {
      schemaVersion = 1,
      header = { subtitle = shop.period, ruleSections = { { title = shop.name, body = shop.desc } } },
      navigation = { stageLayout = "none", modes = tabs, selectedModeId = 2, selectModeActionId = "timedExchangeTab" },
      stagePanel = panel, playerFormation = { mode = "hidden" }, enemyView = { visible = false },
      footer = { primaryAction = primary, farmPolicy = { enabled = false } },
    }
  end

  function M.view(s, args, ctx)
    if s.timedExchange then return exchangeView(s.timedExchange, ctx) end
    local page = base.view(s, args, ctx)
    if canEnter(s, ctx) and not page.footer.pendingDecision then
      local nav = page.navigation
      if nav.modes and #nav.modes > 0 then
        local buttons = page.footer.secondaryActions or {}
        buttons[#buttons + 1] = ui.secondaryAction(shop.name, "timedExchangeTab", { payload = { id = 2 } })
        page.footer.secondaryActions = buttons
      else
        nav.modes, nav.selectedModeId, nav.selectModeActionId = tabs, 1, "timedExchangeTab"
      end
    end
    return page
  end

  function M.checkFormation(s, args, ctx)
    if s.timedExchange then return Trial.check(nil, nil, "请先返回挑战。") end
    return base.checkFormation(s, args, ctx)
  end

  function M.onAction(s, args, ctx)
    local x, a, p = s.timedExchange, args.actionId, args.payload or {}
    if a == "timedExchangeTab" then
      if p.id == 2 and not x and canEnter(s, ctx) then
        s.timedExchange = { items = {}, count = 1 }
        return s, { effect = "reload" }
      elseif p.id == 1 and x and not x.order then
        s.timedExchange = nil
      end
      return s, nil
    end
    if not x then return base.onAction(s, args, ctx) end
    if a == "timedExchangeReload" then return s, { effect = "reload" } end
    if x.order or x.day ~= day(ctx) or not canEnter(s, ctx) then return s, nil end
    local item, r = offers[p.id], entry(x, p.id)
    if not r or not item.open(ctx) then return s, nil end
    local max = cap(item, r)
    if a == "timedExchangeSelect" then
      x.selected, x.count = p.id, 1
    elseif p.id == x.selected and max > 0 then
      if a == "timedExchangeCount" and (p.delta == 1 or p.delta == -1 or p.delta == 10 or p.delta == -10) then
        x.count = aoqi.util.clamp(x.count + p.delta, 1, max)
      elseif a == "timedExchangeBuy" and p.times == x.count and p.times <= max and p.day == x.day
        and p.cost == item.cfg.cost and p.total == x.count * item.price and p.bought == r.total and p.daily == r.daily then
        x.order = { id = x.selected, times = x.count, daily = r.daily, total = r.total, day = x.day }
        return s, fx.mutate("timedExchange", route, { challengeId = ctx.activityId, exchangeId = x.selected, times = x.count },
          { refreshMaterials = true, feedbackTitle = "兑换成功" })
      end
    end
    return s, nil
  end

  -- 118/2 不回传 challengeId。用在途请求绑定商品和原计数，再对照独立回读的 118/1。
  local function matches(x, args, ctx)
    local order, req, ack = x and x.order, args.effect.request, args.ack
    if not order or args.effect.route ~= route or args.effect.kind ~= "timedExchange" or req.challengeId ~= ctx.activityId
      or req.exchangeId ~= order.id or req.times ~= order.times or (ack.exchangeId or 0) ~= order.id
      or (ack.changeSetId or 0) <= 0 or ack.totalTimes ~= order.total + order.times then return false end
    local daily = ack.dailyTimes or 0
    return daily == order.daily + order.times or daily == 0 and order.daily == 0 and offers[order.id].cfg.dailyTimes == 0
  end

  function M.checkMutateAck(s, args, ctx)
    if args.effect.kind == "timedExchange" or args.effect.route == route then
      return s, { ok = matches(s.timedExchange, args, ctx) }
    end
    return base.checkMutateAck(s, args, ctx)
  end

  function M.verifyReload(s, args, ctx)
    if args.effect.kind ~= "timedExchange" and args.effect.route ~= route then
      return base.verifyReload(s, args, ctx)
    end
    local x, ack = s.timedExchange, args.ack
    if not matches(x, args, ctx) then return s, { verified = false } end
    local r = entry(x, x.order.id)
    local ok = r ~= nil and r.total == ack.totalTimes and x.day == day(ctx)
      and r.daily == (x.day == x.order.day and (ack.dailyTimes or 0) or 0)
    if ok then x.order, x.count = nil, 1 end
    return s, { verified = ok }
  end

  return M
end

-- 九宫格自选阵容。名单只在 onRoster 更新时建索引，账号状态只保存选中的实例号。
function Trial.nineRoster(args)
  local byId = {}
  for _, pet in ipairs(args.pets) do byId[pet.petId] = pet end
  return { pets = args.pets, byId = byId }
end

local function member(roster, guest, id)
  if guest and guest.creepsId == id then return guest end
  return roster.byId[id]
end

function Trial.ninePanel(s, roster, guest, panel)
  if not guest then
    panel[#panel + 1] = ui.choiceChips("lineup", "出战方式", {
      { id = 1, label = "当前阵容" }, { id = 2, label = "自选九宫格" },
    }, { s.slots and 2 or 1 }, "lineup")
  end
  if not s.slots then return end
  local positions = {}
  for pos, id in ipairs(s.slots) do
    local pet = member(roster, guest, id)
    positions[pos] = { id = pos, label = pos .. " · " .. (pet and (pet.name or pet.creepsName) or "空位") }
  end
  panel[#panel + 1] = ui.choiceChips("seat", "自选阵容 · 最多九只", positions, { s.seat }, "seat")
  panel[#panel + 1] = ui.modalPickerTrigger("place", "设置 " .. s.seat .. " 号位精灵", "place")
end

function Trial.nineAction(s, args, roster, guest, locked)
  local a, p = args.actionId, args.payload or {}
  if a == "lineup" and not guest then
    if p.id == 1 then
      s.slots = nil
    elseif p.id == 2 and not s.slots then
      s.seat, s.slots = 1, { 0, 0, 0, 0, 0, 0, 0, 0, 0 }
      for _, seat in ipairs(args.formation and args.formation.seats or {}) do
        if roster.byId[seat.petId] and not Trial.get(locked, seat.raceId) then s.slots[seat.seat] = seat.petId end
      end
    end
  elseif s.slots then
    if a == "seat" and s.slots[p.id] then
      s.seat = p.id
    elseif a == "place" then
      local options = { { id = 0, label = "清空该站位" } }
      if guest then options[2] = { id = guest.creepsId, label = "助战 · " .. guest.creepsName } end
      for _, pet in ipairs(roster.pets) do
        if not Trial.get(locked, pet.raceId) and not (guest and guest.raceId == pet.raceId) then
          options[#options + 1] = { id = pet.petId, label = pet.name, subtitle = "等级 " .. pet.level }
        end
      end
      return fx.openPicker("options", "设置 " .. s.seat .. " 号位", "assign", { options = options })
    elseif a == "assign" and p.selected and #p.selected == 1 then
      local id = p.selected[1]
      local pet = member(roster, guest, id)
      if id ~= 0 and (not pet or Trial.get(locked, pet.raceId)) then return nil end
      if id ~= 0 then
        for i, other in ipairs(s.slots) do
          if other == id then s.slots[i] = s.slots[s.seat] break end
        end
      end
      s.slots[s.seat] = id
    end
  end
  return nil
end

function Trial.nineCheck(s, roster, guest, locked, element)
  local seen, any, supported, matches = {}, false, false, false
  for _, id in ipairs(s.slots) do
    if id ~= 0 then
      local pet = member(roster, guest, id)
      if not pet or Trial.get(locked, pet.raceId) then return "阵容中有不可用的精灵，请重新选择。" end
      if seen[pet.raceId] then return "同种精灵只能上阵一只。" end
      seen[pet.raceId], any = true, true
      if pet == guest then supported = true end
      if element and aoqi.util.has(pet.elements, element) then matches = true end
    end
  end
  if guest and not supported then return "请上阵本关助战精灵 " .. guest.creepsName .. "。" end
  if not any then return "请先在准备中选择出战精灵。" end
  if element and not matches then return "至少上阵一只" .. element .. "属性精灵。" end
end

function Trial.nineForm(s, formId, form)
  local ext = form and form.extParams or {}
  local links = {}
  if contains(s.slots, ext.summonMasterPetId) and contains(s.slots, ext.summonedPetId) then
    links.summonMasterPetId, links.summonedPetId = ext.summonMasterPetId, ext.summonedPetId
  end
  return { formId = formId, pos = s.slots, extParams = links }
end

-- 固定助战不占玩家名额，也不能被选作移动或替换的目标。
function Trial.fixedSeatPanel(s, roster, guest, panel)
  local seats = {}
  for i, id in ipairs(s.slots) do
    if i ~= guest.posId then
      local pet = roster.byId[id]
      seats[#seats + 1] = { id = i, label = i .. " · " .. (pet and pet.name or "空位") }
    end
  end
  panel[#panel + 1] = ui.choiceChips("seat", "自选阵容 · 最多五只", seats, { s.seat }, "seat")
  panel[#panel + 1] = ui.modalPickerTrigger("place", "设置 " .. s.seat .. " 号位精灵", "place")
end

function Trial.editFixedSeats(s, args, roster, guest)
  if args.actionId == "seat" and args.payload.id == guest.posId then return nil end
  local effect = Trial.nineAction(s, args, roster, nil, { [tostring(guest.raceId)] = true })
  if s.slots then
    s.slots[guest.posId] = guest.creepsId
    if s.seat == guest.posId then s.seat = guest.posId == 1 and 2 or 1 end
  end
  return effect
end

-- PetVerifyBuffExtension (115)。这四个验证计划都只验一个种族的一只背包实例。
-- 保留原玩法的布阵、战斗和其它写操作，只在这里处理独立的验证进度和回执。
function Trial.withPetVerify(base, activityTable, targetName)
  local M = merge(base)
  local planId, raceId, starRows, levels, rule
  local candidates, byId = {}, {}

  local function plain(text)
    return text:gsub("<.->", ""):gsub("%%%%", "%%")
  end

  function M.init(ctx)
    local s = base.init(ctx)
    local t = ctx.tables
    local activity = Trial.get(t[activityTable], ctx.activityId)
    planId = activity and (activity.petVerifyPlanId or activity.buffPlanId)
    if not planId then return s end
    local plan = Trial.get(t.verify_plan, planId)
    raceId = plan and tonumber(plan.validator)
    assert(raceId and plan.type == "星级", "精灵验证计划与单种族星级规则不符")
    starRows = t.pet_awaken_rare
    levels = Trial.list(Trial.get(t.verify_buff, plan.buffPlanId), "target")
    local lines = {
      "从背包选择一只" .. targetName .. "，按觉醒星数验证，无需上阵。只有超过已验证的最高星数才能提交。"
    }
    for _, row in ipairs(levels) do
      row.effect = plain(row.name) .. "，" .. plain(row.des)
      lines[#lines + 1] = row.target .. " 星 · 鼓舞 " .. row.level .. " 级\n" .. row.effect .. " · 参考战力 " .. row.zdl
    end
    rule = { title = "精灵验证与战斗鼓舞", body = table.concat(lines, "\n\n") }
    return s
  end

  function M.detailRequests(s, info, ctx)
    local requests = base.detailRequests and base.detailRequests(s, info, ctx) or {}
    if not planId then return requests end
    return merge(requests, { challengePetVerifyInfo = { planId = planId } })
  end

  local function levelAt(value)
    if value == nil then return end
    for i = #levels, 1, -1 do
      if levels[i].target <= value then return levels[i] end
    end
  end

  function M.onRoster(s, args, ctx)
    if base.onRoster then s = base.onRoster(s, args, ctx) end
    candidates, byId, s.verifyPicking = {}, {}, nil
    for _, pet in ipairs(args.pets) do
      if pet.raceId == raceId then
        local rare = Trial.get(starRows, pet.awaken)
        if rare then
          local entry = { id = pet.petId, stars = rare.starNum, name = pet.name }
          candidates[#candidates + 1], byId[entry.id] = entry, entry
        end
      end
    end
    table.sort(candidates, function(a, b)
      if a.stars ~= b.stars then return a.stars > b.stars end
      return a.id < b.id
    end)
    return s
  end

  local function readVerify(info)
    local reply = info.details and info.details.challengePetVerifyInfo
    return reply and reply.petVerify
  end

  -- 原版 protobuf 对已返回记录中的缺省星数读 0。缺记录或计划不符不能视为零星。
  local function verifyValue(record)
    if not record or record.planId ~= planId then return nil end
    if record.verifyValue == nil then return 0 end
    if math.type(record.verifyValue) == "integer" then return record.verifyValue end
  end

  function M.onServerInfo(s, info, ctx)
    local value = verifyValue(readVerify(info))
    assert(value ~= nil,
      "精灵验证记录缺失或与当前计划不符，请刷新。")
    s = base.onServerInfo(s, info, ctx)
    -- 0 星即第一档。未激活时保留服务端返回的负值，未读取时才是 nil。
    s.verifyValue, s.verifyPicking = value, nil
    return s
  end

  local function canSubmit(s, pet)
    return pet and s.verifyValue ~= nil and pet.stars > s.verifyValue
  end

  local function changeText(current, pet)
    local nextLevel = levelAt(pet.stars)
    if nextLevel == current then return "可提高记录，鼓舞等级不变" end
    return (current and "可升级至 " or "可激活 ") .. nextLevel.level .. " 级鼓舞"
  end

  function M.view(s, args, ctx)
    local page = base.view(s, args, ctx)
    if not planId then return page end
    local sections = copyList(page.header.ruleSections)
    sections[#sections + 1] = rule
    page.header.ruleSections = sections
    local current, best = levelAt(s.verifyValue), candidates[1]
    local headline = "战斗鼓舞 · 等待读取"
    if current then
      headline = "战斗鼓舞 " .. current.level .. " 级 · 已验证 " .. s.verifyValue .. " 星"
    elseif s.verifyValue ~= nil then
      headline = "战斗鼓舞 · 未验证"
    end
    local content = {
      Kit.row({ Kit.petAvatar(raceId, { size = 32 }), Kit.text(headline, { weight = "bold", flex = 1 }) }),
    }
    if current then content[#content + 1] = Kit.text(current.effect) end
    if s.verifyValue ~= nil then
      local hint = targetName
      if not best then
        hint = hint .. " · 暂无可验证的背包精灵"
      elseif canSubmit(s, best) then
        hint = hint .. " · 最高 " .. best.stars .. " 星，" .. changeText(current, best)
      else
        hint = hint .. " · 暂无更高星数"
      end
      content[#content + 1] = Kit.text(hint, { style = "caption" })
      if canSubmit(s, best) then
        content[#content + 1] = Kit.button("选择验证精灵", { actionId = "chooseVerifyPet" })
      end
    end
    page.stagePanel[#page.stagePanel + 1] = Kit.uiBox("petVerify", Kit.card(Kit.col(content, { gap = "xs" })))
    return page
  end

  function M.onAction(s, args, ctx)
    if args.actionId == "chooseVerifyPet" then
      if not canSubmit(s, candidates[1]) then return s, nil end
      local options, current = {}, levelAt(s.verifyValue)
      for i, pet in ipairs(candidates) do
        local enabled = canSubmit(s, pet)
        options[i] = { id = pet.id, label = pet.name .. " · " .. pet.stars .. " 星 · #" .. pet.id,
          enabled = enabled, subtitle = enabled and changeText(current, pet) or "未超过已验证记录" }
      end
      s.verifyPicking = s.verifyValue
      return s, fx.openPicker("options", "确认验证精灵", "submitVerifyPet", { options = options })
    end
    if args.actionId ~= "submitVerifyPet" then return base.onAction(s, args, ctx) end
    local selected = args.payload and args.payload.selected
    local pet = type(selected) == "table" and #selected == 1 and byId[selected[1]]
    if s.verifyPicking ~= s.verifyValue or not canSubmit(s, pet) then return s, nil end
    s.verifyPicking = nil
    s.verifyPending = { id = pet.id, value = pet.stars }
    local upgraded = levelAt(pet.stars) ~= levelAt(s.verifyValue)
    return s, fx.mutate("verifyPet", "challengeSetPetVerify", { planId = planId, verifyPetId = { pet.id } },
      { feedbackTitle = upgraded and "验证成功，战斗鼓舞已提升" or "验证记录已提高，鼓舞等级不变" })
  end

  local function matches(s, args)
    local pending, req, record = s.verifyPending, args.effect.request, args.ack.petVerify
    return pending and args.effect.route == "challengeSetPetVerify" and req.planId == planId
      and req.verifyPetId and #req.verifyPetId == 1 and req.verifyPetId[1] == pending.id
      and verifyValue(record) == pending.value
  end

  function M.checkMutateAck(s, args, ctx)
    if args.effect.kind ~= "verifyPet" then return base.checkMutateAck(s, args, ctx) end
    return s, { ok = matches(s, args) == true }
  end

  function M.verifyReload(s, args, ctx)
    if args.effect.kind ~= "verifyPet" then return base.verifyReload(s, args, ctx) end
    local value = verifyValue(readVerify(args.info))
    local ok = matches(s, args) and value ~= nil and value == s.verifyValue
      and s.verifyValue >= s.verifyPending.value
    if ok then s.verifyPending = nil end
    return s, { verified = ok == true }
  end

  return M
end

-- ActivityShopExtension (84)。allTime 按 buyTimes 限购，buyTimesInActivity 仅对应 activityLimitCount。
function Trial.shopCounts(info, shopType, activityId)
  local data = info.details and info.details.aoqiGodShopInfo
  assert(data and data.type == shopType and data.activityId == activityId, "商城记录与当前活动不符，请刷新。")
  local counts = {}
  for _, item in ipairs(data.infos or {}) do
    counts[tostring(item.itemId)] = item.buyTimes
  end
  return counts
end

function Trial.shopRemaining(shop, product)
  if not shop.purchases then return 0 end
  return math.max(0, product.limit - (Trial.get(shop.purchases, product.id) or 0))
end

function Trial.shopBuy(shop, shopType, activityId, product, count, title)
  if not shop.purchases or count < 1 or product.limit > 0 and count > Trial.shopRemaining(shop, product) then return nil end
  local bought = Trial.get(shop.purchases, product.id) or 0
  shop.pendingBuy = { itemId = product.id, count = count, expected = product.limit > 0 and bought + count or nil }
  return fx.mutate("exchange", "aoqiGodShopBuy",
    { type = shopType, activityId = activityId, itemId = product.id, count = count }, { feedbackTitle = title })
end

function Trial.shopReceipt(shop, effect, ack, shopType, activityId)
  local req, pending = effect.request, shop.pendingBuy
  return pending ~= nil and effect.route == "aoqiGodShopBuy" and req.type == shopType and ack.type == shopType
    and req.activityId == activityId and ack.activityId == activityId and (ack.changeSetId or 0) > 0
    and req.itemId == pending.itemId and ack.itemId == pending.itemId and req.count == pending.count
    and (not pending.expected or ack.buyTimes == nil or ack.buyTimes >= pending.expected)
end

function Trial.shopVerified(shop, args)
  local pending = shop.pendingBuy
  local req = args.effect.request
  if not shop.purchases or not Trial.shopReceipt(shop, args.effect, args.ack, req.type, req.activityId) then return false end
  local bought = Trial.get(shop.purchases, pending.itemId) or 0
  -- 不限量商品不累计 buyTimes，核对本次变更单和刷新后的商城身份即可。
  if pending.expected and bought < (args.ack.buyTimes or pending.expected) then return false end
  shop.pendingBuy = nil
  return true
end

return Kit
