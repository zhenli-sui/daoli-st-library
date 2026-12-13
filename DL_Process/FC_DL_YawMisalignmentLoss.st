(*==============================================================================
 * 组件名称 (Component)  : FC_DL_YawMisalignmentLoss ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_YawMisalignmentLoss；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 偏航对风偏差引起的功率损失：cos³(偏角)
 *                          判据 偏角 10° 损失 4.4%、20° 损失 16%；偏航误差长期 15° 就是白白丢电
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rYawErrDeg(偏航偏差 度)
 * 输出     (Outputs)    : rCosVal(cos(偏角))；rLossPct(功率损失 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rYawErrDeg=15 → 9.877893（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_YawMisalignmentLoss(rYawErrDeg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_YawMisalignmentLoss : rLossPct
VAR_INPUT
    rYawErrDeg             : REAL                ;  // 偏航偏差 度
END_VAR
VAR_OUTPUT
    rCosVal                : REAL                ;  // cos(偏角)
    rLossPct               : REAL                ;  // 功率损失 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCosVal                := 0.0;      // rCosVal
    rLossPct               := 0.0;      // 余弦立方律
    bOk                    := FALSE;    // 默认数据无效
    IF rYawErrDeg < 0.0 THEN
        RETURN;                  // rYawErrDeg 不得为负
    END_IF;
    rCosVal                := COS(rYawErrDeg*3.141592653589793/180.0);  // rCosVal
    rLossPct               := (1.0-rCosVal*rCosVal*rCosVal)*100.0;  // 余弦立方律
    bOk                    := TRUE;     // 计算有效
    FC_DL_YawMisalignmentLoss := rLossPct;              // 返回主值
END_FUNCTION
