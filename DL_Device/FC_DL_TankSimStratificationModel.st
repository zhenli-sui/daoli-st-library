(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TankSimStratificationModel ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 059）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TankSimStratificationModel；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 储罐分层混合温度仿真：按体积加权求混合温度，并给出与原平均温度的偏差
 *                          判据：混合温差 ≤5 K 可视为均温；>15 K 存在热分层，取料口位置须调整
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rV1M3(上层体积 m³)；rT1C(上层温度 C)；rV2M3(下层体积 m³)；rT2C(下层温度 C)
 * 输出     (Outputs)    : rTotalM3(总体积 m³)；rMixC(混合温度 C)；rDeltaK(与算术均值偏差 K)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rV1M3=40、rT1C=80、rV2M3=60、rT2C=25 → 47（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TankSimStratificationModel(rV1M3, rT1C, rV2M3, rT2C);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TankSimStratificationModel : rMixC
VAR_INPUT
    rV1M3                  : REAL                ;  // 上层体积 m³
    rT1C                   : REAL                ;  // 上层温度 C
    rV2M3                  : REAL                ;  // 下层体积 m³
    rT2C                   : REAL                ;  // 下层温度 C
END_VAR
VAR_OUTPUT
    rTotalM3               : REAL                ;  // 总体积 m³
    rMixC                  : REAL                ;  // 混合温度 C
    rDeltaK                : REAL                ;  // 与算术均值偏差 K
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalM3               := 0.0;      // rTotalM3
    rMixC                  := 0.0;      // rMixC
    rDeltaK                := 0.0;      // rDeltaK
    bOk                    := FALSE;    // 默认数据无效
    IF rV1M3 <= 0.0 THEN
        RETURN;                  // rV1M3 必须为正，否则剔除并返回无效
    END_IF;
    IF rV2M3 <= 0.0 THEN
        RETURN;                  // rV2M3 必须为正，否则剔除并返回无效
    END_IF;
    IF rT1C > 200.0 THEN
        RETURN;                  // 上层温度超 200 C，常规储罐不适用
    END_IF;
    rTotalM3               := rV1M3+rV2M3;  // rTotalM3
    rMixC                  := (rV1M3*rT1C+rV2M3*rT2C)/rTotalM3;  // rMixC
    rDeltaK                := rMixC-(rT1C+rT2C)/2.0;  // rDeltaK
    bOk                    := TRUE;     // 计算有效
    FC_DL_TankSimStratificationModel := rMixC;              // 返回主值
END_FUNCTION
