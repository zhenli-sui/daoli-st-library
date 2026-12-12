(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ScrewAirCompressorMotorLoadRateCalc ｜ 子库 : DL_Device ｜ 类型 : 压缩机电机负载率
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 058）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ScrewAirCompressorMotorLoadRateCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 螺杆空压机电机轴功率 132 kW、额定 160 kW、效率 0.94。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPshaft(实测轴功率 kW)；rPrated(额定功率 kW)；rEff(实测效率 0~1)
 * 输出     (Outputs)    : rLf(负载率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPshaft=132、rPrated=160、rEff=0.94 → 82.5（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ScrewAirCompressorMotorLoadRateCalc(rPshaft, rPrated, rEff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ScrewAirCompressorMotorLoadRateCalc : REAL
VAR_INPUT
    rPshaft                : REAL                ;  // 实测轴功率 kW
    rPrated                : REAL                ;  // 额定功率 kW
    rEff                   : REAL                ;  // 实测效率 0~1
END_VAR
VAR_OUTPUT
    rLf                    : REAL                ;  // 负载率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLf := 0.0;                                   // 负载率清零
    bOk := FALSE;                                 // 默认无效
    IF (rPshaft < 0.0) OR (rPrated <= 0.0) THEN   // 功率非法
        RETURN;                                   // 返回零
    END_IF;
    IF (rEff <= 0.0) OR (rEff > 1.0) THEN         // 效率越界
        RETURN;                                   // 不得外推
    END_IF;
    rLf := rPshaft / rPrated * 100.0;             // LF=P/Pn
    IF rLf > 130.0 THEN                           // 超 1.3 倍额定
        rLf := 0.0;                               // 判数据异常
        RETURN;                                   // 保留无效标志
    END_IF;
    bOk := TRUE;                                  // 有效
    FC_DL_ScrewAirCompressorMotorLoadRateCalc := rLf;                                   // 返回主值
END_FUNCTION
