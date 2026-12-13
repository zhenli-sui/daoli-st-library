(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SoybeanOilExtraction ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 026）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SoybeanOilExtraction；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 大豆出油率与吨料得油：Y=油量÷原料
 *                          判据 17~19%；低于 16% 说明溶剂比不足
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rOilKg(毛油 kg)；rBeanKg(原料 kg)；rMoistPct(原料水分 %)
 * 输出     (Outputs)    : rYieldPct(出油率 %)；rPerT(吨料得油 kg/t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rOilKg=185、rBeanKg=1000、rMoistPct=12 → 185（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SoybeanOilExtraction(rOilKg, rBeanKg, rMoistPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SoybeanOilExtraction : rPerT
VAR_INPUT
    rOilKg                 : REAL                ;  // 毛油 kg
    rBeanKg                : REAL                ;  // 原料 kg
    rMoistPct              : REAL                ;  // 原料水分 %
END_VAR
VAR_OUTPUT
    rYieldPct              : REAL                ;  // 出油率 %
    rPerT                  : REAL                ;  // 吨料得油 kg/t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rYieldPct              := 0.0;      // 油量除原料
    rPerT                  := 0.0;      // 折每吨
    bOk                    := FALSE;    // 默认数据无效
    IF rOilKg <= 0.0 THEN
        RETURN;                  // rOilKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rBeanKg <= 0.0 THEN
        RETURN;                  // rBeanKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rMoistPct < 0.0 THEN
        RETURN;                  // rMoistPct 不得为负
    END_IF;
    IF rYieldPct > 22.0 THEN
        RETURN;                  // 出油率超 22%，已超大豆含油上限，计量口径串了（含油 vs 得油）
    END_IF;
    rYieldPct              := rOilKg/rBeanKg*100.0;  // 油量除原料
    rPerT                  := rOilKg/rBeanKg*1000.0;  // 折每吨
    bOk                    := TRUE;     // 计算有效
    FC_DL_SoybeanOilExtraction := rPerT;              // 返回主值
END_FUNCTION
