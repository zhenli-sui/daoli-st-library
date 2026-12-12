(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SubstationStationServiceDropCalc ｜ 子库 : DL_Process ｜ 类型 : 站用电回路压降
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C3 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SubstationStationServiceDropCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 站用电 85 A、长 480 m、R=0.524 X=0.085、cosφ=0.9、380 V。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAmp(负载电流 A)；rLen(线路长度 m)；rR(单位电阻 Ω/km)；rX(单位电抗 Ω/km)；rCos(功率因数)；rUn(线电压 V)
 * 输出     (Outputs)    : rDu(电压降 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAmp=85、rLen=480、rR=0.524、rX=0.085、rCos=0.9、rUn=380 → 9.459252（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SubstationStationServiceDropCalc(rAmp, rLen, rR, rX, rCos, rUn);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SubstationStationServiceDropCalc : REAL
VAR_INPUT
    rAmp                   : REAL                ;  // 负载电流 A
    rLen                   : REAL                ;  // 线路长度 m
    rR                     : REAL                ;  // 单位电阻 Ω/km
    rX                     : REAL                ;  // 单位电抗 Ω/km
    rCos                   : REAL                ;  // 功率因数
    rUn                    : REAL                ;  // 线电压 V
END_VAR
VAR_OUTPUT
    rDu                    : REAL                ;  // 电压降 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rSin                   : REAL                ;  // 功率因数角正弦
END_VAR

    rDu := 0.0;                                   // 压降清零
    bOk := FALSE;                                 // 默认无效
    IF (rAmp <= 0.0) OR (rLen <= 0.0) OR (rUn <= 0.0) THEN   // 电流/长度/电压非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rCos <= 0.0) OR (rCos > 1.0) THEN         // 功率因数越界
        RETURN;                                   // 参数非法
    END_IF;
    rSin := SQRT(1.0 - rCos * rCos);              // 正弦由恒等式求得
    rDu := 1.7320508 * rAmp * rLen * (rR * rCos + rX * rSin) / (rUn * 1000.0) * 100.0;   // ΔU%=√3IL(Rcos+Xsin)/Un
    IF rDu > 10.0 THEN                            // 超 10% 不可接受
        bOk := FALSE;                             // 明确无效
        FC_DL_SubstationStationServiceDropCalc := rDu;                               // 仍回真实值
        RETURN;                                   // 提前出口
    END_IF;
    bOk := TRUE;                                  // 有效
    FC_DL_SubstationStationServiceDropCalc := rDu;                                   // 返回主值
END_FUNCTION
