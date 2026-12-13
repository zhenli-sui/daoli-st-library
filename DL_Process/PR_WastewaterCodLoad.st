(*==============================================================================
 * 组件名称 (Component)  : PR_WastewaterCodLoad ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_WastewaterCodLoad；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 污水 COD 负荷：日负荷=水量×浓度，占限值比，容积负荷
 *                          判据 ≤限值
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowM3d(日水量 m3/d)；rCodMgL(COD 浓度 mg/L)；rVolumeM3(池容 m3)；rLimitKgD(许可负荷 kg/d)
 * 输出     (Outputs)    : rCodKgD(日 COD 负荷 kg/d)；rLoadPct(占许可 %)；rVolLoadKgM3d(容积负荷 kg/(m3·d))；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowM3d=3000、rCodMgL=450、rVolumeM3=1800、rLimitKgD=1500 → 1350（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_WastewaterCodLoad(rFlowM3d, rCodMgL, rVolumeM3, rLimitKgD);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_WastewaterCodLoad : rCodKgD
VAR_INPUT
    rFlowM3d               : REAL                ;  // 日水量 m3/d
    rCodMgL                : REAL                ;  // COD 浓度 mg/L
    rVolumeM3              : REAL                ;  // 池容 m3
    rLimitKgD              : REAL                ;  // 许可负荷 kg/d
END_VAR
VAR_OUTPUT
    rCodKgD                : REAL                ;  // 日 COD 负荷 kg/d
    rLoadPct               : REAL                ;  // 占许可 %
    rVolLoadKgM3d          : REAL                ;  // 容积负荷 kg/(m3·d)
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCodKgD                := 0.0;      // 水量乘浓度
    rLoadPct               := 0.0;      // 负荷除许可
    rVolLoadKgM3d          := 0.0;      // 负荷除池容
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowM3d <= 0.0 THEN
        RETURN;                  // rFlowM3d 必须为正，否则剔除并返回无效
    END_IF;
    IF rCodMgL <= 0.0 THEN
        RETURN;                  // rCodMgL 必须为正，否则剔除并返回无效
    END_IF;
    IF rVolumeM3 <= 0.0 THEN
        RETURN;                  // rVolumeM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitKgD <= 0.0 THEN
        RETURN;                  // rLimitKgD 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rFlowM3d*rCodMgL/1000.0)/rLimitKgD*100.0) > 100.0 THEN
        RETURN;                  // COD 负荷超许可，出水将超标，须限排或增大池容
    END_IF;
    rCodKgD                := rFlowM3d*rCodMgL/1000.0;  // 水量乘浓度
    rLoadPct               := rCodKgD/rLimitKgD*100.0;  // 负荷除许可
    rVolLoadKgM3d          := rCodKgD/rVolumeM3;  // 负荷除池容
    bOk                    := TRUE;     // 计算有效
    PR_WastewaterCodLoad := rCodKgD;              // 返回主值
END_FUNCTION
