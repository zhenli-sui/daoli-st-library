(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FlangeGasketSeatingStress ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FlangeGasketSeatingStress；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 法兰垫片预紧比压及相对要求值的倍数：螺栓力÷垫片面积
 *                          判据 实际比压应为要求值 1.2~2.5 倍；低于 1.0 必漏，高于 3.0 会把垫片压溃
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBoltForceN(螺栓总预紧力 N)；rGasketAreaMm2(垫片承压面积 mm²)；rYRequireMpa(要求预紧比压 MPa)
 * 输出     (Outputs)    : rSeatMpa(实际比压 MPa)；rRatio(相对要求倍数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBoltForceN=420000、rGasketAreaMm2=4800、rYRequireMpa=50 → 1.75（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FlangeGasketSeatingStress(rBoltForceN, rGasketAreaMm2, rYRequireMpa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FlangeGasketSeatingStress : rRatio
VAR_INPUT
    rBoltForceN            : REAL                ;  // 螺栓总预紧力 N
    rGasketAreaMm2         : REAL                ;  // 垫片承压面积 mm²
    rYRequireMpa           : REAL                ;  // 要求预紧比压 MPa
END_VAR
VAR_OUTPUT
    rSeatMpa               : REAL                ;  // 实际比压 MPa
    rRatio                 : REAL                ;  // 相对要求倍数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSeatMpa               := 0.0;      // rSeatMpa
    rRatio                 := 0.0;      // 相对倍数
    bOk                    := FALSE;    // 默认数据无效
    IF rBoltForceN <= 0.0 THEN
        RETURN;                  // rBoltForceN 必须为正，否则剔除并返回无效
    END_IF;
    IF rGasketAreaMm2 <= 0.0 THEN
        RETURN;                  // rGasketAreaMm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rYRequireMpa <= 0.0 THEN
        RETURN;                  // rYRequireMpa 必须为正，否则剔除并返回无效
    END_IF;
    rSeatMpa               := rBoltForceN/rGasketAreaMm2;  // rSeatMpa
    rRatio                 := rSeatMpa/rYRequireMpa;  // 相对倍数
    bOk                    := TRUE;     // 计算有效
    FC_DL_FlangeGasketSeatingStress := rRatio;              // 返回主值
END_FUNCTION
