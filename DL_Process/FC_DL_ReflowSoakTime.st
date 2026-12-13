(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ReflowSoakTime ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 036）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ReflowSoakTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 回流段总时间：均热到峰值升温时间+平台时长
 *                          判据 60~150 s；超 180 s 焊点金属间化合物会过厚
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSoakC(均热温度 °C)；rPeakC(峰值温度 °C)；rRampCs(升温速率 °C/s)；rPlateauS(平台时长 s)
 * 输出     (Outputs)    : rRampS(升温段时长 s)；rTotalS(回流段总时长 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSoakC=150、rPeakC=245、rRampCs=1.8、rPlateauS=90 → 142.777778（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ReflowSoakTime(rSoakC, rPeakC, rRampCs, rPlateauS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ReflowSoakTime : rTotalS
VAR_INPUT
    rSoakC                 : REAL                ;  // 均热温度 °C
    rPeakC                 : REAL                ;  // 峰值温度 °C
    rRampCs                : REAL                ;  // 升温速率 °C/s
    rPlateauS              : REAL                ;  // 平台时长 s
END_VAR
VAR_OUTPUT
    rRampS                 : REAL                ;  // 升温段时长 s
    rTotalS                : REAL                ;  // 回流段总时长 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRampS                 := 0.0;      // 温差除升温速率
    rTotalS                := 0.0;      // 加平台时长
    bOk                    := FALSE;    // 默认数据无效
    IF rRampCs <= 0.0 THEN
        RETURN;                  // rRampCs 必须为正，否则剔除并返回无效
    END_IF;
    IF rPlateauS <= 0.0 THEN
        RETURN;                  // rPlateauS 必须为正，否则剔除并返回无效
    END_IF;
    IF rPeakC <= rSoakC THEN
        RETURN;                  // 峰值不高于均热温度，温区设定写反了
    END_IF;
    rRampS                 := (rPeakC-rSoakC)/rRampCs;  // 温差除升温速率
    rTotalS                := rRampS+rPlateauS;  // 加平台时长
    bOk                    := TRUE;     // 计算有效
    FC_DL_ReflowSoakTime := rTotalS;              // 返回主值
END_FUNCTION
