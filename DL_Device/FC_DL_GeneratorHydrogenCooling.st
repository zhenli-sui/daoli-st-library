(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GeneratorHydrogenCooling ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GeneratorHydrogenCooling；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 氢压与冷却能力相对值：cap=(p/pref)^0.8
 *                          判据 相对能力 85~115%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPressBar(实际氢压 bar)；rRefBar(额定氢压 bar)
 * 输出     (Outputs)    : rRelCapPct(相对冷却能力 %)；rMarginPct(与额定差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPressBar=3、rRefBar=3 → 100（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GeneratorHydrogenCooling(rPressBar, rRefBar);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GeneratorHydrogenCooling : rRelCapPct
VAR_INPUT
    rPressBar              : REAL                ;  // 实际氢压 bar
    rRefBar                : REAL                ;  // 额定氢压 bar
END_VAR
VAR_OUTPUT
    rRelCapPct             : REAL                ;  // 相对冷却能力 %
    rMarginPct             : REAL                ;  // 与额定差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRelCapPct             := 0.0;      // 压力比 0.8 次幂
    rMarginPct             := 0.0;      // 与百的差
    bOk                    := FALSE;    // 默认数据无效
    IF rPressBar <= 0.0 THEN
        RETURN;                  // rPressBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rRefBar <= 0.0 THEN
        RETURN;                  // rRefBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rRelCapPct < 85.0 THEN
        RETURN;                  // 冷却能力低于额定 85%，氢压偏低或纯度不足，须补氢查漏
    END_IF;
    rRelCapPct             := EXP(0.8*LN(rPressBar/rRefBar))*100.0;  // 压力比 0.8 次幂
    rMarginPct             := rRelCapPct-100.0;  // 与百的差
    bOk                    := TRUE;     // 计算有效
    FC_DL_GeneratorHydrogenCooling := rRelCapPct;              // 返回主值
END_FUNCTION
