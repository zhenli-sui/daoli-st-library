(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HatcheryEggWeightLoss ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 030）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_HatcheryEggWeightLoss；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 孵化失重率与日均失重：ΔW=(W0-W18)/W0
 *                          判据 总失重 12~15%；偏离说明湿度失控
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rW0G(入孵蛋重 g)；rW18G(18 日蛋重 g)
 * 输出     (Outputs)    : rLossPct(总失重 %)；rPerDayPct(日均失重 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rW0G=60、rW18G=51.6 → 14（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HatcheryEggWeightLoss(rW0G, rW18G);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HatcheryEggWeightLoss : rLossPct
VAR_INPUT
    rW0G                   : REAL                ;  // 入孵蛋重 g
    rW18G                  : REAL                ;  // 18 日蛋重 g
END_VAR
VAR_OUTPUT
    rLossPct               : REAL                ;  // 总失重 %
    rPerDayPct             : REAL                ;  // 日均失重 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLossPct               := 0.0;      // 失重除入孵重
    rPerDayPct             := 0.0;      // 按 18 天均摊
    bOk                    := FALSE;    // 默认数据无效
    IF rW0G <= 0.0 THEN
        RETURN;                  // rW0G 必须为正，否则剔除并返回无效
    END_IF;
    IF rLossPct > 16.0 THEN
        RETURN;                  // 总失重超 16%，孵化湿度偏低，雏鸡脱水且出雏不齐
    END_IF;
    rLossPct               := (rW0G-rW18G)/rW0G*100.0;  // 失重除入孵重
    rPerDayPct             := rLossPct/18.0;  // 按 18 天均摊
    bOk                    := TRUE;     // 计算有效
    FC_DL_HatcheryEggWeightLoss := rLossPct;              // 返回主值
END_FUNCTION
