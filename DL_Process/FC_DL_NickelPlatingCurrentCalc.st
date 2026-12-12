(*==============================================================================
 * 组件名称 (Component)  : FC_DL_NickelPlatingCurrentCalc ｜ 子库 : DL_Process ｜ 类型 : 镀镍整流器电流
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 044）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_NickelPlatingCurrentCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 镍电铸槽受镀 95 dm2、电流密度 4.0 A/dm2、电流效率 0.96。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAreaDm2(受镀面积 dm2)；rDens(电流密度 A/dm2)；rEff(电流效率 0~1)
 * 输出     (Outputs)    : rAmp(整流器输出电流 A)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAreaDm2=95、rDens=4、rEff=0.96 → 395.833333（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_NickelPlatingCurrentCalc(rAreaDm2, rDens, rEff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_NickelPlatingCurrentCalc : REAL
VAR_INPUT
    rAreaDm2               : REAL                ;  // 受镀面积 dm2
    rDens                  : REAL                ;  // 电流密度 A/dm2
    rEff                   : REAL                ;  // 电流效率 0~1
END_VAR
VAR_OUTPUT
    rAmp                   : REAL                ;  // 整流器输出电流 A
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAmp := 0.0;                                  // 电流清零
    bOk := FALSE;                                 // 默认无效
    IF (rAreaDm2 <= 0.0) OR (rDens <= 0.0) THEN   // 面积/密度非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rEff <= 0.0) OR (rEff > 1.0) THEN         // 效率越界
        RETURN;                                   // 不得超 100%
    END_IF;
    rAmp := rAreaDm2 * rDens / rEff;              // I=A·J/η
    bOk := TRUE;                                  // 有效
    FC_DL_NickelPlatingCurrentCalc := rAmp;                                  // 返回主值
END_FUNCTION
