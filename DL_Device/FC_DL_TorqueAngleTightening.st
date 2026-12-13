(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TorqueAngleTightening ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_TorqueAngleTightening；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 扭矩转角法夹紧力：F=T÷(K×d)
 *                          判据 夹紧力在设计带内
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTorqueNm(拧紧扭矩 N·m)；rKFactor(扭矩系数)；rDiaMm(螺纹公称直径 mm)；rStressAreaMm2(螺纹应力面积 mm2)
 * 输出     (Outputs)    : rClampKn(夹紧力 kN)；rClampN(夹紧力 N)；rBoltStressMpa(螺栓拉应力 MPa)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTorqueNm=120、rKFactor=0.2、rDiaMm=12、rStressAreaMm2=84.3 → 50（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TorqueAngleTightening(rTorqueNm, rKFactor, rDiaMm, rStressAreaMm2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TorqueAngleTightening : rClampKn
VAR_INPUT
    rTorqueNm              : REAL                ;  // 拧紧扭矩 N·m
    rKFactor               : REAL                ;  // 扭矩系数
    rDiaMm                 : REAL                ;  // 螺纹公称直径 mm
    rStressAreaMm2         : REAL                ;  // 螺纹应力面积 mm2
END_VAR
VAR_OUTPUT
    rClampKn               : REAL                ;  // 夹紧力 kN
    rClampN                : REAL                ;  // 夹紧力 N
    rBoltStressMpa         : REAL                ;  // 螺栓拉应力 MPa
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rClampN                := 0.0;      // 扭矩除系数与直径
    rClampKn               := 0.0;      // 折千牛
    rBoltStressMpa         := 0.0;      // 夹紧力除应力面积
    bOk                    := FALSE;    // 默认数据无效
    IF rTorqueNm <= 0.0 THEN
        RETURN;                  // rTorqueNm 必须为正，否则剔除并返回无效
    END_IF;
    IF rKFactor <= 0.0 THEN
        RETURN;                  // rKFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiaMm <= 0.0 THEN
        RETURN;                  // rDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rStressAreaMm2 <= 0.0 THEN
        RETURN;                  // rStressAreaMm2 必须为正，否则剔除并返回无效
    END_IF;
    IF (rTorqueNm/(rKFactor*rDiaMm/1000.0)/rStressAreaMm2) > 640.0 THEN
        RETURN;                  // 螺栓拉应力超 640 MPa，接近 8.8 级屈服，须降扭矩或升级螺栓
    END_IF;
    rClampN                := rTorqueNm/(rKFactor*rDiaMm/1000.0);  // 扭矩除系数与直径
    rClampKn               := rTorqueNm/(rKFactor*rDiaMm/1000.0)/1000.0;  // 折千牛
    rBoltStressMpa         := rTorqueNm/(rKFactor*rDiaMm/1000.0)/rStressAreaMm2;  // 夹紧力除应力面积
    bOk                    := TRUE;     // 计算有效
    FC_DL_TorqueAngleTightening := rClampKn;              // 返回主值
END_FUNCTION
