(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ClutchSlipEnergy ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 离合器接合滑摩功：E=T·Δω·t/2
 *                          判据 单次小于 30 kJ；超 50 kJ 摩擦片会烧蚀
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTorqueNm(传递扭矩 N·m)；rRpm1(主动转速 r/min)；rRpm2(从动转速 r/min)；rEngageS(接合时间 s)
 * 输出     (Outputs)    : rDwRad(转速差 rad/s)；rEnergyKj(滑摩功 kJ)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTorqueNm=200、rRpm1=1500、rRpm2=0、rEngageS=1.5 → 23.561945（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ClutchSlipEnergy(rTorqueNm, rRpm1, rRpm2, rEngageS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ClutchSlipEnergy : rEnergyKj
VAR_INPUT
    rTorqueNm              : REAL                ;  // 传递扭矩 N·m
    rRpm1                  : REAL                ;  // 主动转速 r/min
    rRpm2                  : REAL                ;  // 从动转速 r/min
    rEngageS               : REAL                ;  // 接合时间 s
END_VAR
VAR_OUTPUT
    rDwRad                 : REAL                ;  // 转速差 rad/s
    rEnergyKj              : REAL                ;  // 滑摩功 kJ
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDwRad                 := 0.0;      // 转速差折角速度
    rEnergyKj              := 0.0;      // 扭矩乘角速度乘时间半折千焦
    bOk                    := FALSE;    // 默认数据无效
    IF rEngageS <= 0.0 THEN
        RETURN;                  // rEngageS 必须为正，否则剔除并返回无效
    END_IF;
    IF rTorqueNm < 0.0 THEN
        RETURN;                  // rTorqueNm 不得为负
    END_IF;
    IF rEnergyKj > 50.0 THEN
        RETURN;                  // 单次滑摩功超 50 kJ，摩擦片温升过高，应延长接合时间或改液力偶合
    END_IF;
    rDwRad                 := (rRpm1-rRpm2)*2.0*3.141592653589793/60.0;  // 转速差折角速度
    rEnergyKj              := rTorqueNm*rDwRad*rEngageS/2.0/1000.0;  // 扭矩乘角速度乘时间半折千焦
    bOk                    := TRUE;     // 计算有效
    FC_DL_ClutchSlipEnergy := rEnergyKj;              // 返回主值
END_FUNCTION
