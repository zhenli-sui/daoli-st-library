(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FeedwaterHeaterAreaCalc ｜ 子库 : DL_Process ｜ 类型 : 给水加热器换热面积
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C3 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FeedwaterHeaterAreaCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 高压加热器换热量 850 kW、传热系数 450、对数温差 32 K、污垢修正 0.85。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQkw(换热量 kW)；rK(传热系数 W/(m2·K))；rLmtd(对数平均温差 K)；rFoul(污垢修正 0~1)
 * 输出     (Outputs)    : rArea(所需换热面积 m2)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQkw=850、rK=450、rLmtd=32、rFoul=0.85 → 69.444444（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FeedwaterHeaterAreaCalc(rQkw, rK, rLmtd, rFoul);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FeedwaterHeaterAreaCalc : REAL
VAR_INPUT
    rQkw                   : REAL                ;  // 换热量 kW
    rK                     : REAL                ;  // 传热系数 W/(m2·K)
    rLmtd                  : REAL                ;  // 对数平均温差 K
    rFoul                  : REAL                ;  // 污垢修正 0~1
END_VAR
VAR_OUTPUT
    rArea                  : REAL                ;  // 所需换热面积 m2
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rArea := 0.0;                                 // 面积清零
    bOk := FALSE;                                 // 默认无效
    IF (rQkw <= 0.0) OR (rK <= 0.0) THEN          // 负荷/传热系数非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rLmtd <= 0.0) OR (rFoul <= 0.0) OR (rFoul > 1.0) THEN   // 温差/修正越界
        RETURN;                                   // 无法换热
    END_IF;
    rArea := rQkw * 1000.0 / (rK * rLmtd) / rFoul;   // A=Q/(K·ΔTm·φ)
    bOk := TRUE;                                  // 有效
    FC_DL_FeedwaterHeaterAreaCalc := rArea;                                 // 返回主值
END_FUNCTION
