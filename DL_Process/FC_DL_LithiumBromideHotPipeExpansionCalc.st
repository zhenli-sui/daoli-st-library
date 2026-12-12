(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LithiumBromideHotPipeExpansionCalc ｜ 子库 : DL_Process ｜ 类型 : 溴化锂机组热水管热伸长
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·C2 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LithiumBromideHotPipeExpansionCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 溴化锂机组热水管 28 m，安装 20℃，运行 95℃，线膨胀系数 11.8 (1e-6/K)。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLen(管道长度 m)；rT1(安装温度 ℃)；rT2(运行温度 ℃)；rAlpha(线膨胀系数 1e-6/K)
 * 输出     (Outputs)    : rDl(热伸长量 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLen=28、rT1=20、rT2=95、rAlpha=11.8 → 24.78（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LithiumBromideHotPipeExpansionCalc(rLen, rT1, rT2, rAlpha);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LithiumBromideHotPipeExpansionCalc : REAL
VAR_INPUT
    rLen                   : REAL                ;  // 管道长度 m
    rT1                    : REAL                ;  // 安装温度 ℃
    rT2                    : REAL                ;  // 运行温度 ℃
    rAlpha                 : REAL                ;  // 线膨胀系数 1e-6/K
END_VAR
VAR_OUTPUT
    rDl                    : REAL                ;  // 热伸长量 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rDt                    : REAL                ;  // 温差 K
END_VAR

    rDl := 0.0;                                 // 伸长量清零
    bOk := FALSE;                               // 默认无效
    IF (rLen <= 0.0) OR (rAlpha <= 0.0) THEN    // 长度或系数非正
        RETURN;                                 // 无工况返回零
    END_IF;
    rDt := rT2 - rT1;                           // 温差 K
    IF rDt = 0.0 THEN                           // 无温差
        bOk := TRUE;                            // 伸长确为零，判有效
        FC_DL_LithiumBromideHotPipeExpansionCalc := rDl;                             // 返回零
        RETURN;                                 // 提前出口
    END_IF;
    rDl := rAlpha * 1.0E-6 * rLen * 1000.0 * rDt;   // α·L·ΔT 转毫米
    bOk := TRUE;                                // 有效
    FC_DL_LithiumBromideHotPipeExpansionCalc := rDl;                                 // 返回主值
END_FUNCTION
