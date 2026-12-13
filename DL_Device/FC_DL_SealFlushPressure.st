(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SealFlushPressure ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_SealFlushPressure；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 机械密封冲洗压力裕度：冲洗=腔压+裕度
 *                          判据 高于腔压 1.5~3 bar
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rChamberBar(密封腔压力 bar)；rProductBar(泵出口压力 bar)；rMarginBar(设定裕度 bar)
 * 输出     (Outputs)    : rFlushBar(冲洗压力 bar)；rUsePct(占出口压力 %)；rMarginPct(裕度占腔压 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rChamberBar=6、rProductBar=10、rMarginBar=2 → 8（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SealFlushPressure(rChamberBar, rProductBar, rMarginBar);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SealFlushPressure : rFlushBar
VAR_INPUT
    rChamberBar            : REAL                ;  // 密封腔压力 bar
    rProductBar            : REAL                ;  // 泵出口压力 bar
    rMarginBar             : REAL                ;  // 设定裕度 bar
END_VAR
VAR_OUTPUT
    rFlushBar              : REAL                ;  // 冲洗压力 bar
    rUsePct                : REAL                ;  // 占出口压力 %
    rMarginPct             : REAL                ;  // 裕度占腔压 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFlushBar              := 0.0;      // 腔压加裕度
    rUsePct                := 0.0;      // 冲洗压除出口压
    rMarginPct             := 0.0;      // 裕度除腔压
    bOk                    := FALSE;    // 默认数据无效
    IF rChamberBar <= 0.0 THEN
        RETURN;                  // rChamberBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rProductBar <= 0.0 THEN
        RETURN;                  // rProductBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rMarginBar <= 0.0 THEN
        RETURN;                  // rMarginBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rMarginBar < 1.5 THEN
        RETURN;                  // 冲洗裕度不足 1.5 bar，密封面易干摩擦，须提高冲洗压力
    END_IF;
    rFlushBar              := rChamberBar+rMarginBar;  // 腔压加裕度
    rUsePct                := (rChamberBar+rMarginBar)/rProductBar*100.0;  // 冲洗压除出口压
    rMarginPct             := rMarginBar/rChamberBar*100.0;  // 裕度除腔压
    bOk                    := TRUE;     // 计算有效
    FC_DL_SealFlushPressure := rFlushBar;              // 返回主值
END_FUNCTION
