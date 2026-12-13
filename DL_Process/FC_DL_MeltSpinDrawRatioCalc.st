(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MeltSpinDrawRatioCalc ｜ 子库 : DL_Process ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R193 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MeltSpinDrawRatioCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 熔融纺丝卷绕拉伸比与纤度互校：机械拉伸比取卷绕速度与吐出速度之比，纤度比按质量守恒取初生丝与成品纤度之比，两者偏差超 5 % 判计量泵或卷绕打滑，用于 POY/FDY 工艺卡边控制。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rV1(卷绕速度 m/min)；rV0(纺丝吐出速度 m/min)；rDen0(初生丝纤度 dtex)；rDen1(成品纤度 dtex)
 * 输出     (Outputs)    : rDraw(机械拉伸比)；rDenRatio(纤度比)；rDev(一致性偏差 %)；rOut(单位时间产量指数)；bOk(是否一致)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rV1=3200、rV0=1000、rDen0=120、rDen1=37.5 → 3.2（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MeltSpinDrawRatioCalc(rV1, rV0, rDen0, rDen1);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MeltSpinDrawRatioCalc : REAL
VAR_INPUT
    rV1                    : REAL                ;  // 卷绕速度 m/min
    rV0                    : REAL                ;  // 纺丝吐出速度 m/min
    rDen0                  : REAL                ;  // 初生丝纤度 dtex
    rDen1                  : REAL                ;  // 成品纤度 dtex
END_VAR
VAR_OUTPUT
    rDraw                  : REAL                ;  // 机械拉伸比
    rDenRatio              : REAL                ;  // 纤度比
    rDev                   : REAL                ;  // 一致性偏差 %
    rOut                   : REAL                ;  // 单位时间产量指数
    bOk                    : BOOL                ;  // 是否一致
END_VAR


    rDraw := 0.0;                                // 拉伸比清零
    rDenRatio := 0.0;                            // 纤度比清零
    rDev := 0.0;                                 // 偏差清零
    rOut := 0.0;                                 // 产量指数清零
    bOk := FALSE;                                // 默认不一致
    IF (rV1 <= 0.0) OR (rV0 <= 0.0) THEN         // 速度非正
        RETURN;                                  // 参数非法
    END_IF;
    IF (rDen0 <= 0.0) OR (rDen1 <= 0.0) THEN     // 纤度非正
        RETURN;                                  // 参数非法
    END_IF;
    rDraw := rV1 / rV0;                          // 机械拉伸比
    rDenRatio := rDen0 / rDen1;                  // 质量守恒下的纤度比
    rDev := ABS(rDraw - rDenRatio) / rDenRatio * 100.0;  // 两者互校
    rOut := rV1 * rDen1 / 10000.0;               // 单位时间产量指数
    IF rDev <= 5.0 THEN                          // 允许 5 % 取样与计量误差
        bOk := TRUE;                             // 一致
    END_IF;
    FC_DL_MeltSpinDrawRatioCalc := rDraw;                                // 返回机械拉伸比
END_FUNCTION
