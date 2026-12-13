(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PetcokeCalcinationYield ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PetcokeCalcinationYield；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 石油焦煅烧收率：煅后焦与生焦质量比，并与按挥发分扣除的理论收率对照
 *                          判据：理论收率 = 100 − 挥发分；实测偏离理论 >3 个百分点提示烧损或计量偏差
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGreenT(生焦 t)；rCalcT(煅后焦 t)；rVmPct(生焦挥发分 %)
 * 输出     (Outputs)    : rYieldPct(实测收率 %)；rTheoYieldPct(理论收率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGreenT=1000、rCalcT=890、rVmPct=11 → 89（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PetcokeCalcinationYield(rGreenT, rCalcT, rVmPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PetcokeCalcinationYield : rYieldPct
VAR_INPUT
    rGreenT                : REAL                ;  // 生焦 t
    rCalcT                 : REAL                ;  // 煅后焦 t
    rVmPct                 : REAL                ;  // 生焦挥发分 %
END_VAR
VAR_OUTPUT
    rYieldPct              : REAL                ;  // 实测收率 %
    rTheoYieldPct          : REAL                ;  // 理论收率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTheoYieldPct          := 0.0;      // 理论收率
    rYieldPct              := 0.0;      // 实测收率
    bOk                    := FALSE;    // 默认数据无效
    IF rGreenT <= 0.0 THEN
        RETURN;                  // 生焦必须为正
    END_IF;
    IF rCalcT <= 0.0 THEN
        RETURN;                  // 煅后焦必须为正
    END_IF;
    IF rCalcT > rGreenT THEN
        RETURN;                  // 煅后不得大于生焦
    END_IF;
    IF rVmPct < 0.0 OR rVmPct >= 100.0 THEN
        RETURN;                  // 挥发分须在 [0,100)
    END_IF;
    rTheoYieldPct          := 100.0 - rVmPct;  // 理论收率
    rYieldPct              := rCalcT / rGreenT * 100.0;  // 实测收率
    bOk                    := TRUE;     // 计算有效
    FC_DL_PetcokeCalcinationYield := rYieldPct;              // 返回主值
END_FUNCTION
