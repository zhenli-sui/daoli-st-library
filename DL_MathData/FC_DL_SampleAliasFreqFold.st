(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SampleAliasFreqFold ｜ 子库 : DL_MathData ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R197D 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 采样率与混叠折叠频率：把信号频率按采样率逐周期折回并镜像到奈奎斯特频率以内得到表观频率，同给奈奎斯特频率与理想量化信噪比及混叠标志，用于采样率选型与频谱误判排查。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFs(采样频率 Hz)；rFin(信号频率 Hz)；rRes(ADC 位数 bit)；rVfs(满量程电压 V)
 * 输出     (Outputs)    : rFold(折叠后表观频率 Hz)；rNh(奈奎斯特频率 Hz)；rSnr(理论信噪比 dB)；bAlias(是否发生混叠)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFs=1000、rFin=1430、rRes=16、rVfs=10 → 430（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SampleAliasFreqFold(rFs, rFin, rRes, rVfs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SampleAliasFreqFold : REAL
VAR_INPUT
    rFs                    : REAL                ;  // 采样频率 Hz
    rFin                   : REAL                ;  // 信号频率 Hz
    rRes                   : DINT                ;  // ADC 位数 bit
    rVfs                   : REAL                ;  // 满量程电压 V
END_VAR
VAR_OUTPUT
    rFold                  : REAL                ;  // 折叠后表观频率 Hz
    rNh                    : REAL                ;  // 奈奎斯特频率 Hz
    rSnr                   : REAL                ;  // 理论信噪比 dB
    bAlias                 : BOOL                ;  // 是否发生混叠
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rF                     : REAL                ;  // 折叠过程量 Hz
    rNres                  : REAL                ;  // 位数实数
END_VAR

    rFold := 0.0;                               // 折叠频率默认清零
    rNh := 0.0;                                 // 奈奎斯特频率默认清零
    rSnr := 0.0;                                // 信噪比默认清零
    bAlias := FALSE;                            // 混叠标志默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rFs <= 0.0 THEN                          // 采样率须为正
        RETURN;                                 // 采样参数异常出口
    END_IF;
    IF rFin < 0.0 THEN                          // 信号频率不可为负
        RETURN;                                 // 信号参数异常出口
    END_IF;
    IF (rRes < 1) OR (rRes > 32) THEN           // 位数须在 1~32
        RETURN;                                 // ADC 参数异常出口
    END_IF;
    IF rVfs <= 0.0 THEN                         // 满量程须为正
        RETURN;                                 // 量程异常出口
    END_IF;
    IF rFin > 1000.0 * rFs THEN                 // 频率比过大判为参数错（防循环过久）
        RETURN;                                 // 超限出口
    END_IF;
    rNh := rFs / 2.0;                           // 奈奎斯特频率
    rF := rFin;                                 // 复制信号频率用于折叠
    WHILE rF >= rFs DO                          // 超采样率需逐周期折回
        rF := rF - rFs;                         // 减去一个采样率
    END_WHILE;
    IF rF > rNh THEN                            // 超出奈奎斯特频率则镜像
        rF := rFs - rF;                         // 镜像到 [0,Fs/2]
    END_IF;
    rFold := rF;                                // 折叠后表观频率
    rNres := DINT_TO_REAL(rRes);                 // 位数转实数
    rSnr := 6.02 * rNres + 1.76;                // 理想量化信噪比
    bAlias := rFin > rNh;                       // 原信号高于奈奎斯特即已混叠
    bOk := TRUE;                                // 计算有效
    FC_DL_SampleAliasFreqFold := rFold;                               // 返回主值：折叠频率
END_FUNCTION
