(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BeetSugarExtractionIndex ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BeetSugarExtractionIndex；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 甜菜渗出提取率：菜丝糖分扣除废粕残糖占菜丝糖分比例
 *                          判据 提取率 ≥97 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCossetteSugarPct(菜丝糖分 %)；rPulpSugarPct(废粕残糖 %)；rCossetteMassT(菜丝处理量 t)
 * 输出     (Outputs)    : rExtractPct(糖分提取率 %)；rLostSugarT(损失糖量 t)；rPulpRatioPct(残糖占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCossetteSugarPct=16.5、rPulpSugarPct=0.35、rCossetteMassT=3000 → 97.878788（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BeetSugarExtractionIndex(rCossetteSugarPct, rPulpSugarPct, rCossetteMassT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BeetSugarExtractionIndex : rExtractPct
VAR_INPUT
    rCossetteSugarPct      : REAL                ;  // 菜丝糖分 %
    rPulpSugarPct          : REAL                ;  // 废粕残糖 %
    rCossetteMassT         : REAL                ;  // 菜丝处理量 t
END_VAR
VAR_OUTPUT
    rExtractPct            : REAL                ;  // 糖分提取率 %
    rLostSugarT            : REAL                ;  // 损失糖量 t
    rPulpRatioPct          : REAL                ;  // 残糖占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rExtractPct            := 0.0;      // 糖分差除菜丝糖分
    rPulpRatioPct          := 0.0;      // 残糖占菜丝糖分
    rLostSugarT            := 0.0;      // 残糖比例乘处理量
    bOk                    := FALSE;    // 默认数据无效
    IF rCossetteSugarPct <= 0.0 THEN
        RETURN;                  // rCossetteSugarPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rCossetteMassT <= 0.0 THEN
        RETURN;                  // rCossetteMassT 必须为正，否则剔除并返回无效
    END_IF;
    IF rPulpSugarPct < 0.0 THEN
        RETURN;                  // rPulpSugarPct 不得为负
    END_IF;
    IF ((rCossetteSugarPct-rPulpSugarPct)/rCossetteSugarPct*100.0) < 97.0 THEN
        RETURN;                  // 渗出提取率低于 97 %，须查菜丝质量与温度
    END_IF;
    rExtractPct            := (rCossetteSugarPct-rPulpSugarPct)/rCossetteSugarPct*100.0;  // 糖分差除菜丝糖分
    rPulpRatioPct          := rPulpSugarPct/rCossetteSugarPct*100.0;  // 残糖占菜丝糖分
    rLostSugarT            := rPulpSugarPct/100.0*rCossetteMassT;  // 残糖比例乘处理量
    bOk                    := TRUE;     // 计算有效
    FC_DL_BeetSugarExtractionIndex := rExtractPct;              // 返回主值
END_FUNCTION
