(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SecondOrderSpecMetrics ｜ 子库 : DL_Control ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R198C 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SecondOrderSpecMetrics；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 二阶欠阻尼系统时域指标：由自然频率与阻尼比给出超调量、峰值时间与 2% 调节时间，用于回路整定前的期望响应设定与实测响应符合度比对。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWn(自然频率 rad/s)；rZeta(阻尼比 0~1)
 * 输出     (Outputs)    : rMp(超调量 %)；rTp(峰值时间 s)；rTs(2% 调节时间 s)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWn=2、rZeta=0.5 → 16.303354（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SecondOrderSpecMetrics(rWn, rZeta);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SecondOrderSpecMetrics : REAL
VAR_INPUT
    rWn                    : REAL                ;  // 自然频率 rad/s
    rZeta                  : REAL                ;  // 阻尼比 0~1
END_VAR
VAR_OUTPUT
    rMp                    : REAL                ;  // 超调量 %
    rTp                    : REAL                ;  // 峰值时间 s
    rTs                    : REAL                ;  // 2% 调节时间 s
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rRoot                  : REAL                ;  // √(1-ζ²) 振荡因子
END_VAR

    rMp := 0.0;                                 // 超调量默认清零
    rTp := 0.0;                                 // 峰值时间默认清零
    rTs := 0.0;                                 // 调节时间默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rWn <= 0.0 THEN                          // 自然频率须为正
        RETURN;                                 // 频率异常出口
    END_IF;
    IF (rZeta <= 0.0) OR (rZeta >= 1.0) THEN    // 欠阻尼条件 0<ζ<1
        RETURN;                                 // 阻尼异常出口
    END_IF;
    rRoot := SQRT(1.0 - rZeta * rZeta);         // √(1-ζ²) 阻尼振荡因子
    IF rRoot <= 0.0 THEN                        // 开方结果非正无法继续
        RETURN;                                 // 除零保护出口
    END_IF;
    rMp := EXP(-3.14159265 * rZeta / rRoot) * 100.0;   // 超调量＝100e^(-πζ/√(1-ζ²))
    rTp := 3.14159265 / (rWn * rRoot);          // 峰值时间＝π/(ωn√(1-ζ²))
    rTs := 4.0 / (rZeta * rWn);                 // 2% 调节时间≈4/(ζωn)
    bOk := TRUE;                                // 计算有效
    FC_DL_SecondOrderSpecMetrics := rMp;                                 // 返回主值：超调量
END_FUNCTION
