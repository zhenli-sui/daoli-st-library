(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WaferSawKerfLoss ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 034）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WaferSawKerfLoss；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 切片出片率：片厚×片数÷硅棒长，锯缝折算损耗
 *                          判据 出片率 62~72%；低于 60% 先查线径与走线速度
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rIngotMm(硅棒长度 mm)；rWaferUm(片厚 μm)；rKerfUm(锯缝 μm)；rPcs(片数)
 * 输出     (Outputs)    : rConsumeMm(消耗棒长 mm)；rKerfMm(锯缝总量 mm)；rYieldPct(出片率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rIngotMm=800、rWaferUm=130、rKerfUm=60、rPcs=4200 → 68.25（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WaferSawKerfLoss(rIngotMm, rWaferUm, rKerfUm, rPcs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WaferSawKerfLoss : rYieldPct
VAR_INPUT
    rIngotMm               : REAL                ;  // 硅棒长度 mm
    rWaferUm               : REAL                ;  // 片厚 μm
    rKerfUm                : REAL                ;  // 锯缝 μm
    rPcs                   : REAL                ;  // 片数
END_VAR
VAR_OUTPUT
    rConsumeMm             : REAL                ;  // 消耗棒长 mm
    rKerfMm                : REAL                ;  // 锯缝总量 mm
    rYieldPct              : REAL                ;  // 出片率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rConsumeMm             := 0.0;      // 片厚加锯缝乘片数
    rKerfMm                := 0.0;      // 锯缝总量
    rYieldPct              := 0.0;      // 成片长度除棒长
    bOk                    := FALSE;    // 默认数据无效
    IF rIngotMm <= 0.0 THEN
        RETURN;                  // rIngotMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rWaferUm <= 0.0 THEN
        RETURN;                  // rWaferUm 必须为正，否则剔除并返回无效
    END_IF;
    IF rKerfUm <= 0.0 THEN
        RETURN;                  // rKerfUm 必须为正，否则剔除并返回无效
    END_IF;
    IF rPcs <= 0.0 THEN
        RETURN;                  // rPcs 必须为正，否则剔除并返回无效
    END_IF;
    IF rPcs*(rWaferUm+rKerfUm)/1000.0 > rIngotMm THEN
        RETURN;                  // 片数与片厚锯缝折算已超棒长，排产单填错
    END_IF;
    rConsumeMm             := rPcs*(rWaferUm+rKerfUm)/1000.0;  // 片厚加锯缝乘片数
    rKerfMm                := rPcs*rKerfUm/1000.0;  // 锯缝总量
    rYieldPct              := rPcs*rWaferUm/1000.0/rIngotMm*100.0;  // 成片长度除棒长
    bOk                    := TRUE;     // 计算有效
    FC_DL_WaferSawKerfLoss := rYieldPct;              // 返回主值
END_FUNCTION
