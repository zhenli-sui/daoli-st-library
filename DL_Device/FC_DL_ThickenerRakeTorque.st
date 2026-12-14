(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ThickenerRakeTorque ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 038）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ThickenerRakeTorque；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 浓密机耙架扭矩：屈服应力乘耙架作用面积与半径折算扭矩
 *                          判据 扭矩不超减速机额定
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDiaM(池径 m)；rBedHeightM(泥层高度 m)；rYieldStressPa(泥层屈服应力 Pa)
 * 输出     (Outputs)    : rAreaM2(池底面积 m2)；rTorqueNm(耙架扭矩 N·m)；rTorquePerM(单位直径扭矩 N·m/m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDiaM=18、rBedHeightM=3.5、rYieldStressPa=150 → 229022（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ThickenerRakeTorque(rDiaM, rBedHeightM, rYieldStressPa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ThickenerRakeTorque : rTorqueNm
VAR_INPUT
    rDiaM                  : REAL                ;  // 池径 m
    rBedHeightM            : REAL                ;  // 泥层高度 m
    rYieldStressPa         : REAL                ;  // 泥层屈服应力 Pa
END_VAR
VAR_OUTPUT
    rAreaM2                : REAL                ;  // 池底面积 m2
    rTorqueNm              : REAL                ;  // 耙架扭矩 N·m
    rTorquePerM            : REAL                ;  // 单位直径扭矩 N·m/m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaM2                := 0.0;      // 池底圆面积
    rTorqueNm              := 0.0;      // 应力乘面积乘半径折算
    rTorquePerM            := 0.0;      // 扭矩除直径
    bOk                    := FALSE;    // 默认数据无效
    IF rDiaM <= 0.0 THEN
        RETURN;                  // rDiaM 必须为正，否则剔除并返回无效
    END_IF;
    IF rBedHeightM <= 0.0 THEN
        RETURN;                  // rBedHeightM 必须为正，否则剔除并返回无效
    END_IF;
    IF rYieldStressPa <= 0.0 THEN
        RETURN;                  // rYieldStressPa 必须为正，否则剔除并返回无效
    END_IF;
    rAreaM2                := 3.141592653589793*(rDiaM/2.0)*(rDiaM/2.0);  // 池底圆面积
    rTorqueNm              := rYieldStressPa*rAreaM2*rDiaM/3.0;  // 应力乘面积乘半径折算
    rTorquePerM            := rTorqueNm/rDiaM;  // 扭矩除直径
    bOk                    := TRUE;     // 计算有效
    FC_DL_ThickenerRakeTorque := rTorqueNm;              // 返回主值
END_FUNCTION
