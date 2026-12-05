local MOD = SMODS.current_mod
local CAP = 10
local CHANCES = { 2, 3, 4 }

MOD.optional_features = { retrigger_joker = true }

local function cfg()
    return MOD.config
end

local function active()
    return G.GAME and G.GAME.rtj and G.STAGE == G.STAGES.RUN
        and G.GAME.selected_back and G.GAME.selected_back.effect
        and G.GAME.selected_back.effect.center.key == 'b_rtj_retrigger'
end

local PASSIVE = {
    j_four_fingers = true, j_credit_card = true, j_chaos = true, j_pareidolia = true, j_shortcut = true,
    j_to_the_moon = true, j_juggler = true, j_drunkard = true, j_troubadour = true, j_smeared = true,
    j_ring_master = true, j_merry_andy = true, j_oops = true, j_astronomer = true, j_splash = true,
}
local CASH_ONLY = { j_golden = true, j_cloud_9 = true, j_satellite = true, j_delayed_grat = true }

local function can_retrigger(card)
    local key = card and card.config and card.config.center and card.config.center.key
    if not key or PASSIVE[key] then return false end
    if CASH_ONLY[key] then return G.GAME and G.GAME.rtj and G.GAME.rtj.cash or false end
    return true
end

local function odds(from_roll)
    local den = (G.GAME and G.GAME.rtj and G.GAME.rtj.den) or cfg().chance or 3
    local oops = G.GAME and G.GAME.rtj and G.GAME.rtj.oops
    if active() and oops then
        return SMODS.get_probability_vars(G.GAME.selected_back, 1, den, 'rtj_retrigger', from_roll)
    end
    return 1, den
end

local function log(msg)
    sendInfoMessage(msg, 'RetriggerJoker')
end

local function roll_chain()
    local num, den = odds(true)
    local n = 0
    while n < CAP and pseudorandom('rtj_retrigger') < num / den do
        n = n + 1
    end
    return n
end

SMODS.Atlas {
    key = 'back',
    path = 'rtj_back.png',
    px = 71,
    py = 95,
}

SMODS.Back {
    key = 'retrigger',
    atlas = 'back',
    pos = { x = 0, y = 0 },
    loc_vars = function(self, info_queue, back)
        local num, den, oops, cash
        if active() and (back or G.rtj_viewing) == G.GAME.selected_back then
            num, den = odds(false)
            oops, cash = G.GAME.rtj.oops, G.GAME.rtj.cash
        else
            num, den = 1, cfg().chance or 3
            oops, cash = cfg().oops, cfg().cash
        end
        local key = 'b_rtj_retrigger' .. (oops and '_oops' or '') .. (cash and '_cash' or '')
        return { key = key, vars = { num, den, CAP } }
    end,
    apply = function(self, back)
        G.GAME.rtj = { den = cfg().chance or 3, oops = not not cfg().oops, cash = not not cfg().cash }
        log(('Run start: 1 in %d, oops=%s, cash=%s, cap=%d'):format(G.GAME.rtj.den, tostring(G.GAME.rtj.oops), tostring(G.GAME.rtj.cash), CAP))
    end,
    calculate = function(self, back, context)
        if context.retrigger_joker_check and G.GAME.rtj and context.other_card
            and context.other_card.ability and context.other_card.ability.set == 'Joker' then
            local n = roll_chain()
            if n > 0 then
                log(('Ante %d: %s retriggered x%d'):format(G.GAME.round_resets.ante or 0, context.other_card.config.center.key, n))
                local ret
                for _ = 1, n do
                    ret = { repetitions = 1, message_card = context.other_card, extra = ret }
                end
                return ret
            end
        end
    end,
}

local back_ui = Back.generate_UI
function Back:generate_UI(...)
    G.rtj_viewing = self
    local ok, r = pcall(back_ui, self, ...)
    G.rtj_viewing = nil
    if not ok then error(r, 0) end
    return r
end

local gen_ui = Card.generate_UIBox_ability_table
function Card:generate_UIBox_ability_table(vars_only)
    if vars_only then return gen_ui(self, vars_only) end
    local t = gen_ui(self, vars_only)
    if type(t) == 'table' and t.info and cfg().show_tooltip and active()
        and self.ability and self.ability.set == 'Joker' and can_retrigger(self) then
        local num, den = odds(false)
        generate_card_ui({ set = 'Other', key = 'rtj_odds', vars = { num, den, CAP } }, t)
    end
    return t
end

local dollar_bonus = Card.calculate_dollar_bonus
function Card:calculate_dollar_bonus()
    local ret, ret_opts = dollar_bonus(self)
    if type(ret) == 'number' and ret ~= 0 and active() and G.GAME.rtj.cash
        and self.ability and self.ability.set == 'Joker' then
        local n = roll_chain()
        if n > 0 then
            local opts = {}
            for k, v in pairs(ret_opts or {}) do opts[k] = v end
            ret_opts = opts
            log(('Ante %d: %s cash $%s x%d'):format(G.GAME.round_resets.ante or 0, self.config.center.key, tostring(ret), n + 1))
            if not ret_opts.text then
                ret_opts.text = localize { type = 'name_text', set = ret_opts.set or self.config.center.set, key = ret_opts.key or self.config.center.key } .. ' x' .. (n + 1)
            end
            for _ = 1, n do
                card_eval_status_text(self, 'extra', nil, nil, nil, { message = localize('k_again_ex'), colour = G.C.FILTER })
            end
            return ret * (n + 1), ret_opts
        end
    end
    return ret, ret_opts
end

local function hud_text()
    local num, den = odds(false)
    return num .. ' in ' .. den
end

G.rtj_live = G.rtj_live or { odds = '', t = 0 }

local function refresh_live()
    if active() then G.rtj_live.odds = hud_text() end
end

local function remove_hud()
    if G.rtj_hud then
        G.rtj_hud:remove()
        G.rtj_hud = nil
    end
end

local function make_hud()
    remove_hud()
    if not (cfg().show_hud and active() and G.deck) then return end
    refresh_live()
    G.rtj_hud = UIBox {
        definition = {
            n = G.UIT.ROOT,
            config = { align = 'cm', padding = 0.06, r = 0.1, colour = G.C.BLACK, emboss = 0.05 },
            nodes = {
                { n = G.UIT.R, config = { align = 'cm' }, nodes = {
                    { n = G.UIT.T, config = { text = localize('rtj_hud_again'), scale = 0.35, colour = G.C.FILTER, shadow = true } },
                } },
                { n = G.UIT.R, config = { align = 'cm' }, nodes = {
                    { n = G.UIT.T, config = { ref_table = G.rtj_live, ref_value = 'odds', scale = 0.35, colour = G.C.GREEN, shadow = true } },
                } },
            },
        },
        config = { align = 'tm', offset = { x = 0, y = -0.15 }, major = G.deck, bond = 'Weak' },
    }
end

local start_run = Game.start_run
function Game:start_run(args)
    remove_hud()
    start_run(self, args)
    make_hud()
end

local game_update = Game.update
function Game:update(dt)
    game_update(self, dt)
    if G.TIMERS and G.TIMERS.REAL - G.rtj_live.t > 0.5 then
        G.rtj_live.t = G.TIMERS.REAL
        refresh_live()
    end
    if G.rtj_hud then
        if not (cfg().show_hud and active()) then
            remove_hud()
        end
    elseif cfg().show_hud and active() and G.deck then
        make_hud()
    end
end

if JokerDisplay and JokerDisplay.Global_Definitions then
    JokerDisplay.Global_Definitions.Replace = JokerDisplay.Global_Definitions.Replace or {}
    local current
    JokerDisplay.Global_Definitions.Replace.rtj_odds = {
        priority = -1000,
        is_replaced_func = function(card, custom_parent)
            current = card
            return cfg().show_jokerdisplay and active() and card.ability and card.ability.set == 'Joker' and can_retrigger(card) or false
        end,
        replace_extra = function()
            local rows = {}
            local def = current and JokerDisplay.Definitions[current.config.center.key]
            if def and def.extra then
                local base = def.extra_config or {}
                for _, row in ipairs(def.extra) do
                    local new_row = {}
                    for _, node in ipairs(row) do
                        local copy = {}
                        for k, v in pairs(node) do copy[k] = v end
                        copy.colour = copy.colour or base.colour
                        copy.scale = copy.scale or base.scale
                        new_row[#new_row + 1] = copy
                    end
                    rows[#rows + 1] = new_row
                end
            end
            refresh_live()
            rows[#rows + 1] = {
                { text = localize('rtj_hud_again') .. ' ', colour = G.C.GREEN, scale = 0.3 },
                { ref_table = 'G.rtj_live', ref_value = 'odds', colour = G.C.GREEN, scale = 0.3 },
            }
            return rows
        end,
    }
end

MOD.config_tab = function()
    local c = cfg()
    local jd_row = JokerDisplay and { n = G.UIT.R, config = { align = 'cm' }, nodes = {
        create_toggle({ label = localize('rtj_cfg_jd'), ref_table = c, ref_value = 'show_jokerdisplay', w = 6,
            callback = function()
                if JokerDisplay.update_all_joker_display then JokerDisplay.update_all_joker_display(true, true, 'rtj') end
            end }),
    } } or nil
    local current = 1
    for i, v in ipairs(CHANCES) do if v == c.chance then current = i end end
    return {
        n = G.UIT.ROOT,
        config = { align = 'cm', padding = 0.1, colour = G.C.CLEAR },
        nodes = {
            { n = G.UIT.R, config = { align = 'cm' }, nodes = {
                create_option_cycle({
                    label = localize('rtj_cfg_chance'),
                    options = { '1 in 2', '1 in 3', '1 in 4' },
                    current_option = current,
                    opt_callback = 'rtj_set_chance',
                    w = 4,
                    scale = 0.8,
                }),
            } },
            { n = G.UIT.R, config = { align = 'cm' }, nodes = {
                create_toggle({ label = localize('rtj_cfg_oops'), ref_table = c, ref_value = 'oops', w = 6 }),
            } },
            { n = G.UIT.R, config = { align = 'cm' }, nodes = {
                create_toggle({ label = localize('rtj_cfg_cash'), ref_table = c, ref_value = 'cash', w = 6 }),
            } },
            { n = G.UIT.R, config = { align = 'cm' }, nodes = {
                create_toggle({ label = localize('rtj_cfg_hud'), ref_table = c, ref_value = 'show_hud', w = 6 }),
            } },
            { n = G.UIT.R, config = { align = 'cm' }, nodes = {
                create_toggle({ label = localize('rtj_cfg_tooltip'), ref_table = c, ref_value = 'show_tooltip', w = 6 }),
            } },
            jd_row,
        },
    }
end

G.FUNCS.rtj_set_chance = function(args)
    cfg().chance = CHANCES[args.to_key] or 3
end
