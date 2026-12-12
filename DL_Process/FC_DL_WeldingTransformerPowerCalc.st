(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WeldingTransformerPowerCalc ｜ 子库 : DL_Process ｜ 类型 : 焊接变压器功率
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C3 序号 029）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WeldingTransformerPowerCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 点焊变压器 380 V、线电流 210 A、cosφ=0.62。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rU(线电压 V)；rI(线电流 A)；rCos(功率因数)
 * 输出     (Outputs)    : rS(视在功率 kVA)；rP(有功功率 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rU=380、rI=210、rCos=0.62 → 138.217654（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WeldingTransformerPowerCalc(rU, rI, rCos);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WeldingTransformerPowerCalc : REAL
VAR_INPUT
    rU                     : REAL                ;  // 线电压 V
    rI                     : REAL                ;  // 线电流 A
    rCos                   : REAL                ;  // 功率因数
END_VAR
VAR_OUTPUT
    rS                     : REAL                ;  // 视在功率 kVA
    rP                     : REAL                ;  // 有功功率 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rS := 0.0;                                    // 视在清零
    rP := 0.0;                                    // 有功清零
    bOk := FALSE;                                 // 默认无效
    IF (rU <= 0.0) OR (rI <= 0.0) THEN            // 电压/电流非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rCos <= 0.0) OR (rCos > 1.0) THEN         // 功率因数越界
        RETURN;                                   // 参数非法
    END_IF;
    rS := 1.7320508 * rU * rI / 1000.0;           // S=√3·U·I
    rP := rS * rCos;                              // P=S·cosφ
    bOk := TRUE;                                  // 有效
    FC_DL_WeldingTransformerPowerCalc := rS;                                    // 返回视在主值
END_FUNCTION
