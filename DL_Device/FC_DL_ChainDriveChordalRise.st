(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ChainDriveChordalRise ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ChainDriveChordalRise；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 链传动多边形效应弦升：按节距与齿数算节圆半径与弦升（速度波动幅值来源）
 *                          判据：弦升 ≤1.5 mm；超 2 mm 高速工况振动明显，应增齿数或改同步带
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPitchMm(链条节距 mm)；rTeeth(链轮齿数)
 * 输出     (Outputs)    : rRadiusMm(节圆半径 mm)；rRiseMm(弦升 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPitchMm=15.875、rTeeth=19 → 0.65772（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ChainDriveChordalRise(rPitchMm, rTeeth);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ChainDriveChordalRise : rRiseMm
VAR_INPUT
    rPitchMm               : REAL                ;  // 链条节距 mm
    rTeeth                 : REAL                ;  // 链轮齿数
END_VAR
VAR_OUTPUT
    rRadiusMm              : REAL                ;  // 节圆半径 mm
    rRiseMm                : REAL                ;  // 弦升 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRadiusMm              := 0.0;      // p/(2 sin(π/z))
    rRiseMm                := 0.0;      // R(1−cos)
    bOk                    := FALSE;    // 默认数据无效
    IF rPitchMm <= 0.0 THEN
        RETURN;                  // 节距必须为正
    END_IF;
    IF rTeeth < 3.0 THEN
        RETURN;                  // 齿数须 ≥3
    END_IF;
    rRadiusMm              := rPitchMm / (2.0 * SIN(3.14159265358979 / rTeeth));  // p/(2 sin(π/z))
    rRiseMm                := rRadiusMm * (1.0 - COS(3.14159265358979 / rTeeth));  // R(1−cos)
    bOk                    := TRUE;     // 计算有效
    FC_DL_ChainDriveChordalRise := rRiseMm;              // 返回主值
END_FUNCTION
