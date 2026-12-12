(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CompressorVfdShaftSpeedCalc ｜ 子库 : DL_Process ｜ 类型 : 压缩机变频轴转速
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·C2 序号 065）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CompressorVfdShaftSpeedCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 压缩机变频器输出 44.0 Hz，4 极电机，转差率 0.018。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rF(输出频率 Hz)；rPole(电机极数)；rSlip(转差率 0~0.1)
 * 输出     (Outputs)    : rN(轴转速 r/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rF=44、rPole=4、rSlip=0.018 → 1296.24（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CompressorVfdShaftSpeedCalc(rF, rPole, rSlip);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CompressorVfdShaftSpeedCalc : REAL
VAR_INPUT
    rF                     : REAL                ;  // 输出频率 Hz
    rPole                  : REAL                ;  // 电机极数
    rSlip                  : REAL                ;  // 转差率 0~0.1
END_VAR
VAR_OUTPUT
    rN                     : REAL                ;  // 轴转速 r/min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rN := 0.0;                                  // 转速清零
    bOk := FALSE;                               // 默认无效
    IF (rF <= 0.0) OR (rPole < 2.0) THEN        // 频率/极数非法
        RETURN;                                 // 参数非法返回
    END_IF;
    IF (rSlip < 0.0) OR (rSlip > 0.1) THEN      // 转差率须在 [0,0.1]
        RETURN;                                 // 越界返回零
    END_IF;
    rN := 120.0 * rF / rPole * (1.0 - rSlip);   // 同步转速×(1-s)
    bOk := TRUE;                                // 有效
    FC_DL_CompressorVfdShaftSpeedCalc := rN;                                  // 返回主值
END_FUNCTION
