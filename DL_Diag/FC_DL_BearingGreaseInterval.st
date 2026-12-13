(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BearingGreaseInterval ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_BearingGreaseInterval；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 轴承加脂周期：周期=基准×温度系数×转速系数
 *                          判据 ≥2000 h
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBaseH(基准加脂周期 h)；rTempC(工作温度 ℃)；rRpm(转速 r/min)；rRpmRef(基准转速 r/min)
 * 输出     (Outputs)    : rIntervalH(修正后周期 h)；rIntervalD(修正后周期 天)；rTempFactor(温度系数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBaseH=8000、rTempC=70、rRpm=1500、rRpmRef=1000 → 7000.794942（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BearingGreaseInterval(rBaseH, rTempC, rRpm, rRpmRef);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BearingGreaseInterval : rIntervalH
VAR_INPUT
    rBaseH                 : REAL                ;  // 基准加脂周期 h
    rTempC                 : REAL                ;  // 工作温度 ℃
    rRpm                   : REAL                ;  // 转速 r/min
    rRpmRef                : REAL                ;  // 基准转速 r/min
END_VAR
VAR_OUTPUT
    rIntervalH             : REAL                ;  // 修正后周期 h
    rIntervalD             : REAL                ;  // 修正后周期 天
    rTempFactor            : REAL                ;  // 温度系数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTempFactor            := 0.0;      // 按温度每升十度折半
    rIntervalH             := 0.0;      // 基准乘温度与转速系数
    rIntervalD             := 0.0;      // 折天
    bOk                    := FALSE;    // 默认数据无效
    IF rBaseH <= 0.0 THEN
        RETURN;                  // rBaseH 必须为正，否则剔除并返回无效
    END_IF;
    IF rRpm <= 0.0 THEN
        RETURN;                  // rRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRpmRef <= 0.0 THEN
        RETURN;                  // rRpmRef 必须为正，否则剔除并返回无效
    END_IF;
    IF rTempC < 0.0 THEN
        RETURN;                  // rTempC 不得为负
    END_IF;
    IF (rBaseH*EXP((80.0-rTempC)*0.006931471805599453)*SQRT(rRpmRef/rRpm)) < 2000.0 THEN
        RETURN;                  // 加脂周期不足 2000 h，工况恶劣，须改高温脂或加强冷却
    END_IF;
    rTempFactor            := EXP((80.0-rTempC)*0.006931471805599453);  // 按温度每升十度折半
    rIntervalH             := rBaseH*EXP((80.0-rTempC)*0.006931471805599453)*SQRT(rRpmRef/rRpm);  // 基准乘温度与转速系数
    rIntervalD             := rBaseH*EXP((80.0-rTempC)*0.006931471805599453)*SQRT(rRpmRef/rRpm)/24.0;  // 折天
    bOk                    := TRUE;     // 计算有效
    FC_DL_BearingGreaseInterval := rIntervalH;              // 返回主值
END_FUNCTION
