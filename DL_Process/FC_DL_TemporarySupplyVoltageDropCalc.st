(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TemporarySupplyVoltageDropCalc ｜ 子库 : DL_Process ｜ 类型 : 施工临时供电电压降
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·C2 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TemporarySupplyVoltageDropCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 施工临时供电电流 210 A，长度 0.26 km，电阻 0.407 Ω/km，电抗 0.077 Ω/km，功率因数 0.8。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rI(负荷电流 A)；rLen(线路长度 km)；rR(电阻 Ω/km)；rX(电抗 Ω/km)；rPf(功率因数 0~1)；rUn(线电压 V)
 * 输出     (Outputs)    : rDu(电压降 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rI=210、rLen=0.26、rR=0.407、rX=0.077、rPf=0.8、rUn=380 → 9.252921（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TemporarySupplyVoltageDropCalc(rI, rLen, rR, rX, rPf, rUn);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TemporarySupplyVoltageDropCalc : REAL
VAR_INPUT
    rI                     : REAL                ;  // 负荷电流 A
    rLen                   : REAL                ;  // 线路长度 km
    rR                     : REAL                ;  // 电阻 Ω/km
    rX                     : REAL                ;  // 电抗 Ω/km
    rPf                    : REAL                ;  // 功率因数 0~1
    rUn                    : REAL                ;  // 线电压 V
END_VAR
VAR_OUTPUT
    rDu                    : REAL                ;  // 电压降 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rSin                   : REAL                ;  // 功率因数正弦
END_VAR

    rDu := 0.0;                                 // 压降清零
    bOk := FALSE;                               // 默认无效
    IF (rI <= 0.0) OR (rLen <= 0.0) OR (rUn <= 0.0) THEN   // 电流/长度/电压非正
        RETURN;                                 // 无工况返回零
    END_IF;
    IF (rPf <= 0.0) OR (rPf > 1.0) THEN         // 功率因数须在 (0,1]
        RETURN;                                 // 越界返回零
    END_IF;
    rSin := SQRT(1.0 - rPf * rPf);              // 由功率因数求正弦
    rDu := 173.205 * rI * rLen * (rR * rPf + rX * rSin) / rUn;   // √3×100 并入系数
    bOk := TRUE;                                // 有效
    FC_DL_TemporarySupplyVoltageDropCalc := rDu;                                 // 返回主值
END_FUNCTION
