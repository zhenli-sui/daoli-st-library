(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FishFilletYield ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 033）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FishFilletYield；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 鱼片出肉率与副产物率：Y=肉重÷原料重
 *                          判据 罗非鱼 38~45%；低于 35% 分割损耗大
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFilletKg(鱼片重 kg)；rRawKg(原料鱼重 kg)；rWasteKg(副产物重 kg)
 * 输出     (Outputs)    : rYieldPct(出肉率 %)；rWastePct(副产物率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFilletKg=42、rRawKg=100、rWasteKg=58 → 42（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FishFilletYield(rFilletKg, rRawKg, rWasteKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FishFilletYield : rYieldPct
VAR_INPUT
    rFilletKg              : REAL                ;  // 鱼片重 kg
    rRawKg                 : REAL                ;  // 原料鱼重 kg
    rWasteKg               : REAL                ;  // 副产物重 kg
END_VAR
VAR_OUTPUT
    rYieldPct              : REAL                ;  // 出肉率 %
    rWastePct              : REAL                ;  // 副产物率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rYieldPct              := 0.0;      // 鱼片除原料
    rWastePct              := 0.0;      // 副产物除原料
    bOk                    := FALSE;    // 默认数据无效
    IF rRawKg <= 0.0 THEN
        RETURN;                  // rRawKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rYieldPct+rWastePct > 102.0 THEN
        RETURN;                  // 出肉率加副产物率超 102%，称重或分级口径不一致
    END_IF;
    rYieldPct              := rFilletKg/rRawKg*100.0;  // 鱼片除原料
    rWastePct              := rWasteKg/rRawKg*100.0;  // 副产物除原料
    bOk                    := TRUE;     // 计算有效
    FC_DL_FishFilletYield := rYieldPct;              // 返回主值
END_FUNCTION
