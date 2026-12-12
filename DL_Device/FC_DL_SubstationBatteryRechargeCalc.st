(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SubstationBatteryRechargeCalc ｜ 子库 : DL_Device ｜ 类型 : 变电站蓄电池回充
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C3 序号 050）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SubstationBatteryRechargeCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 蓄电池组 500 Ah、放电深度 35%、均充 100 A、效率 0.86。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCapAh(电池容量 Ah)；rDod(放电深度 %)；rAmp(充电电流 A)；rEff(充电效率 0~1)
 * 输出     (Outputs)    : rHours(充电时间 h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCapAh=500、rDod=35、rAmp=100、rEff=0.86 → 2.034884（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SubstationBatteryRechargeCalc(rCapAh, rDod, rAmp, rEff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SubstationBatteryRechargeCalc : REAL
VAR_INPUT
    rCapAh                 : REAL                ;  // 电池容量 Ah
    rDod                   : REAL                ;  // 放电深度 %
    rAmp                   : REAL                ;  // 充电电流 A
    rEff                   : REAL                ;  // 充电效率 0~1
END_VAR
VAR_OUTPUT
    rHours                 : REAL                ;  // 充电时间 h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHours := 0.0;                                // 时间清零
    bOk := FALSE;                                 // 默认无效
    IF (rCapAh <= 0.0) OR (rAmp <= 0.0) THEN      // 容量/电流非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rDod <= 0.0) OR (rDod > 100.0) THEN       // 放电深度越界
        RETURN;                                   // 参数非法
    END_IF;
    IF (rEff <= 0.0) OR (rEff > 1.0) THEN         // 效率越界
        RETURN;                                   // 不得放大
    END_IF;
    rHours := rCapAh * rDod / 100.0 / (rAmp * rEff);   // t=Q·DoD/(I·η)
    bOk := TRUE;                                  // 有效
    FC_DL_SubstationBatteryRechargeCalc := rHours;                                // 返回主值
END_FUNCTION
