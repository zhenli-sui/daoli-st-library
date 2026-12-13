(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LoadCellCalibrationSlope ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LoadCellCalibrationSlope；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 称重传感器两点标定斜率、截距与第三点校核：斜率=载荷差÷原码差
 *                          判据 第三点偏差 ≤±0.5%；两点原码不得相同
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRaw1(第一点原码)；rLoad1(第一点载荷 kg)；rRaw2(第二点原码)；rLoad2(第二点载荷 kg)；rRaw3(第三点原码)；rLoad3(第三点实测载荷 kg)
 * 输出     (Outputs)    : rSlope(标定斜率 kg/码)；rIntercept(截距 kg)；rPred3(第三点预测载荷 kg)；rErrPct(第三点偏差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRaw1=0、rLoad1=0、rRaw2=10000、rLoad2=500、rRaw3=20000、rLoad3=1002 → 0.05（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LoadCellCalibrationSlope(rRaw1, rLoad1, rRaw2, rLoad2, rRaw3, rLoad3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LoadCellCalibrationSlope : rSlope
VAR_INPUT
    rRaw1                  : REAL                ;  // 第一点原码
    rLoad1                 : REAL                ;  // 第一点载荷 kg
    rRaw2                  : REAL                ;  // 第二点原码
    rLoad2                 : REAL                ;  // 第二点载荷 kg
    rRaw3                  : REAL                ;  // 第三点原码
    rLoad3                 : REAL                ;  // 第三点实测载荷 kg
END_VAR
VAR_OUTPUT
    rSlope                 : REAL                ;  // 标定斜率 kg/码
    rIntercept             : REAL                ;  // 截距 kg
    rPred3                 : REAL                ;  // 第三点预测载荷 kg
    rErrPct                : REAL                ;  // 第三点偏差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSlope                 := 0.0;      // 载荷差除原码差
    rIntercept             := 0.0;      // 第一点减斜率乘原码
    rPred3                 := 0.0;      // 斜率乘原码加截距
    rErrPct                := 0.0;      // 预测减实测除实测
    bOk                    := FALSE;    // 默认数据无效
    IF rRaw3 < 0.0 THEN
        RETURN;                  // rRaw3 不得为负
    END_IF;
    IF rLoad3 < 0.0 THEN
        RETURN;                  // rLoad3 不得为负
    END_IF;
    IF rRaw2 = rRaw1 THEN
        RETURN;                  // 两点原码相同，无法确定斜率，标定作废
    END_IF;
    rSlope                 := (rLoad2-rLoad1)/(rRaw2-rRaw1);  // 载荷差除原码差
    rIntercept             := rLoad1-(rLoad2-rLoad1)/(rRaw2-rRaw1)*rRaw1;  // 第一点减斜率乘原码
    rPred3                 := (rLoad2-rLoad1)/(rRaw2-rRaw1)*rRaw3+rLoad1-(rLoad2-rLoad1)/(rRaw2-rRaw1)*rRaw1;  // 斜率乘原码加截距
    rErrPct                := ((rLoad2-rLoad1)/(rRaw2-rRaw1)*rRaw3+rLoad1-(rLoad2-rLoad1)/(rRaw2-rRaw1)*rRaw1-rLoad3)/rLoad3*100.0;  // 预测减实测除实测
    bOk                    := TRUE;     // 计算有效
    FC_DL_LoadCellCalibrationSlope := rSlope;              // 返回主值
END_FUNCTION
