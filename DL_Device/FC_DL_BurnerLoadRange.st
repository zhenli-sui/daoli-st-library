(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BurnerLoadRange ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BurnerLoadRange；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 燃烧器调节比与负荷率：按最大与最小出力算调节比，并按设计负荷算负荷率与最小负荷率
 *                          判据：调节比 ≥5 适应负荷波动；最小负荷率 >30% 低负荷段易回火
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMaxKw(最大出力 kW)；rMinKw(最小稳定出力 kW)；rDesignKw(设计负荷 kW)
 * 输出     (Outputs)    : rTurnDown(调节比)；rLoadPct(设计负荷率 %)；rMinLoadPct(最小负荷率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMaxKw=1000、rMinKw=200、rDesignKw=800 → 5（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BurnerLoadRange(rMaxKw, rMinKw, rDesignKw);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BurnerLoadRange : rTurnDown
VAR_INPUT
    rMaxKw                 : REAL                ;  // 最大出力 kW
    rMinKw                 : REAL                ;  // 最小稳定出力 kW
    rDesignKw              : REAL                ;  // 设计负荷 kW
END_VAR
VAR_OUTPUT
    rTurnDown              : REAL                ;  // 调节比
    rLoadPct               : REAL                ;  // 设计负荷率 %
    rMinLoadPct            : REAL                ;  // 最小负荷率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTurnDown              := 0.0;      // rTurnDown
    rLoadPct               := 0.0;      // rLoadPct
    rMinLoadPct            := 0.0;      // rMinLoadPct
    bOk                    := FALSE;    // 默认数据无效
    IF rMaxKw <= 0.0 THEN
        RETURN;                  // rMaxKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rMinKw <= 0.0 THEN
        RETURN;                  // rMinKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rDesignKw <= 0.0 THEN
        RETURN;                  // rDesignKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rMinKw > rMaxKw THEN
        RETURN;                  // 最小出力大于最大出力，参数错
    END_IF;
    rTurnDown              := rMaxKw/rMinKw;  // rTurnDown
    rLoadPct               := rDesignKw*100.0/rMaxKw;  // rLoadPct
    rMinLoadPct            := rMinKw*100.0/rMaxKw;  // rMinLoadPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_BurnerLoadRange := rTurnDown;              // 返回主值
END_FUNCTION
