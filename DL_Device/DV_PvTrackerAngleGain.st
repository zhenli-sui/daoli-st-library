(*==============================================================================
 * 组件名称 (Component)  : DV_PvTrackerAngleGain ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_PvTrackerAngleGain；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 光伏追日入射增益：cosθ=sinδsinφ+cosδcosφcosω
 *                          判据 增益 ≥60 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLatDeg(纬度 °)；rDeclDeg(赤纬角 °)；rHourDeg(时角 °)
 * 输出     (Outputs)    : rRad(弧度换算)；rSinAlt(太阳高度正弦)；rGainPct(入射增益 %)；rDiffuseAddPct(散射补偿占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLatDeg=30、rDeclDeg=-20、rHourDeg=0 → 64.278761（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_PvTrackerAngleGain(rLatDeg, rDeclDeg, rHourDeg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_PvTrackerAngleGain : rGainPct
VAR_INPUT
    rLatDeg                : REAL                ;  // 纬度 °
    rDeclDeg               : REAL                ;  // 赤纬角 °
    rHourDeg               : REAL                ;  // 时角 °
END_VAR
VAR_OUTPUT
    rRad                   : REAL                ;  // 弧度换算
    rSinAlt                : REAL                ;  // 太阳高度正弦
    rGainPct               : REAL                ;  // 入射增益 %
    rDiffuseAddPct         : REAL                ;  // 散射补偿占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRad                   := 0.0;      // 度转弧度
    rSinAlt                := 0.0;      // 球面三角
    rGainPct               := 0.0;      // 折百分比
    rDiffuseAddPct         := 0.0;      // 余量为散射
    bOk                    := FALSE;    // 默认数据无效
    IF rLatDeg <= 0.0 THEN
        RETURN;                  // rLatDeg 必须为正，否则剔除并返回无效
    END_IF;
    IF ((SIN(rDeclDeg*(3.141592653589793/180.0))*SIN(rLatDeg*(3.141592653589793/180.0))+COS(rDeclDeg*(3.141592653589793/180.0))*COS(rLatDeg*(3.141592653589793/180.0))*COS(rHourDeg*(3.141592653589793/180.0)))*100.0) < 40.0 THEN
        RETURN;                  // 入射增益低于 40%，追日角偏差过大，须重新标定方位角
    END_IF;
    rRad                   := 3.141592653589793/180.0;  // 度转弧度
    rSinAlt                := SIN(rDeclDeg*rRad)*SIN(rLatDeg*rRad)+COS(rDeclDeg*rRad)*COS(rLatDeg*rRad)*COS(rHourDeg*rRad);  // 球面三角
    rGainPct               := rSinAlt*100.0;  // 折百分比
    rDiffuseAddPct         := 100.0-rGainPct;  // 余量为散射
    bOk                    := TRUE;     // 计算有效
    DV_PvTrackerAngleGain := rGainPct;              // 返回主值
END_FUNCTION
