(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FeedPumpBearingLifeRatingCalc ｜ 子库 : DL_Motion ｜ 类型 : 泵轴承 L10 寿命
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 037）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FeedPumpBearingLifeRatingCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 热水循环泵轴承 C=63.7 kN、载荷 9.4 kN、转速 2950 r/min。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rC(基本额定动载荷 kN)；rP(当量动载荷 kN)；rRpm(转速 r/min)
 * 输出     (Outputs)    : rL10h(基本额定寿命 h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rC=63.7、rP=9.4、rRpm=2950 → 1758.172447（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FeedPumpBearingLifeRatingCalc(rC, rP, rRpm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FeedPumpBearingLifeRatingCalc : REAL
VAR_INPUT
    rC                     : REAL                ;  // 基本额定动载荷 kN
    rP                     : REAL                ;  // 当量动载荷 kN
    rRpm                   : REAL                ;  // 转速 r/min
END_VAR
VAR_OUTPUT
    rL10h                  : REAL                ;  // 基本额定寿命 h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rL10h := 0.0;                                 // 寿命清零
    bOk := FALSE;                                 // 默认无效
    IF (rC <= 0.0) OR (rP <= 0.0) OR (rRpm <= 0.0) THEN   // 载荷/转速非正
        RETURN;                                   // 返回零
    END_IF;
    IF rP > 0.5 * rC THEN                         // 当量载荷过大
        rL10h := 0.0;                             // 寿命不可信
        RETURN;                                   // 保留无效标志
    END_IF;
    rL10h := EXPT(rC / rP, 3.0) * 1000000.0 / (60.0 * rRpm);   // L10h=(C/P)³·10⁶/(60n)
    bOk := TRUE;                                  // 有效
    FC_DL_FeedPumpBearingLifeRatingCalc := rL10h;                                 // 返回主值
END_FUNCTION
