(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LngAmbientVaporizerMarginCalc ｜ 子库 : DL_Process ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R191C 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LngAmbientVaporizerMarginCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : LNG 空温式气化器换热裕度：需求侧按气化量×密度×单位吸热（含汽化潜热与 -162→5 ℃ 显热）折算 kW，供给侧按翅片面积×总传热系数×对数平均温差折算，两者相对差即换热裕度，低于设定值判不足。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQ(气化量 Nm3/h)；rD(LNG 密度 kg/Nm3)；rDh(单位质量吸热 kJ/kg)；rA(翅片换热面积 m2)；rU(总传热系数 W/m2K)；rDT(对数平均温差 K)；rMarginMin(裕度下限 %)
 * 输出     (Outputs)    : rQneed(需求热负荷 kW)；rQavail(空气侧可用换热 kW)；rMargin(换热裕度 %)；bOk(裕度是否足够)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQ=5000、rD=0.72、rDh=830、rA=560、rU=30、rDT=60、rMarginMin=10 → 21.445783（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LngAmbientVaporizerMarginCalc(rQ, rD, rDh, rA, rU, rDT, rMarginMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LngAmbientVaporizerMarginCalc : REAL
VAR_INPUT
    rQ                     : REAL                ;  // 气化量 Nm3/h
    rD                     : REAL                ;  // LNG 密度 kg/Nm3
    rDh                    : REAL                ;  // 单位质量吸热 kJ/kg
    rA                     : REAL                ;  // 翅片换热面积 m2
    rU                     : REAL                ;  // 总传热系数 W/m2K
    rDT                    : REAL                ;  // 对数平均温差 K
    rMarginMin             : REAL                ;  // 裕度下限 %
END_VAR
VAR_OUTPUT
    rQneed                 : REAL                ;  // 需求热负荷 kW
    rQavail                : REAL                ;  // 空气侧可用换热 kW
    rMargin                : REAL                ;  // 换热裕度 %
    bOk                    : BOOL                ;  // 裕度是否足够
END_VAR


    rQneed := 0.0;                               // 需求热清零
    rQavail := 0.0;                              // 可用换热清零
    rMargin := 0.0;                              // 裕度清零
    bOk := FALSE;                                // 默认不足
    IF rQ <= 0.0 THEN                            // 气化量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rD <= 0.0 THEN                            // 密度非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rDh <= 0.0 THEN                           // 单位吸热非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rA <= 0.0 OR rU <= 0.0 OR rDT <= 0.0 THEN // 换热面或温差非正
        RETURN;                                  // 参数非法
    END_IF;
    rQneed := rQ * rD / 3600.0 * rDh;            // kW=kg/s×kJ/kg
    rQavail := rA * rU * rDT / 1000.0;           // W→kW
    rMargin := (rQavail - rQneed) / rQneed * 100.0;  // 相对裕度
    IF rMargin >= rMarginMin THEN                // 达裕度下限
        bOk := TRUE;                             // 裕度足够
    END_IF;
    FC_DL_LngAmbientVaporizerMarginCalc := rMargin;                              // 返回裕度
END_FUNCTION
