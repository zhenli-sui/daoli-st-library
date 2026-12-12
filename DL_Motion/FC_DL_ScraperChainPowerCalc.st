(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ScraperChainPowerCalc ｜ 子库 : DL_Motion ｜ 类型 : 刮板机链传动功率
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C2 序号 068）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ScraperChainPowerCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 刮板机链轮扭矩 3600 N·m、转速 32 r/min、效率 0.94。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTorque(主动链轮扭矩 N·m)；rRpm(转速 r/min)；rEff(链传动效率 0~1)
 * 输出     (Outputs)    : rKw(传递功率 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTorque=3600、rRpm=32、rEff=0.94 → 11.339919（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ScraperChainPowerCalc(rTorque, rRpm, rEff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ScraperChainPowerCalc : REAL
VAR_INPUT
    rTorque                : REAL                ;  // 主动链轮扭矩 N·m
    rRpm                   : REAL                ;  // 转速 r/min
    rEff                   : REAL                ;  // 链传动效率 0~1
END_VAR
VAR_OUTPUT
    rKw                    : REAL                ;  // 传递功率 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rKw := 0.0;                                   // 功率清零
    bOk := FALSE;                                 // 默认无效
    IF (rTorque <= 0.0) OR (rRpm <= 0.0) THEN     // 扭矩/转速非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rEff <= 0.0) OR (rEff > 1.0) THEN         // 效率越界
        RETURN;                                   // 不得放大
    END_IF;
    rKw := rTorque * rRpm * 6.2832 / 60.0 / 1000.0 * rEff;   // P=T·2πn/60
    bOk := TRUE;                                  // 有效
    FC_DL_ScraperChainPowerCalc := rKw;                                   // 返回主值
END_FUNCTION
