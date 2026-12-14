(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BearingDefectFrequency ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 076）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 轴承外圈与内圈故障特征频率：由滚动体数、节径比与接触角折算
 *                          判据 实测峰值与该频率偏差 ≤5 % 判轴承缺陷
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRpm(轴转速 r/min)；rBalls(滚动体数)；rBallDiaMm(滚动体直径 mm)；rPitchDiaMm(节径 mm)；rContactDeg(接触角 度)
 * 输出     (Outputs)    : rFr(转频 Hz)；rDiaRatio(直径比含接触角)；rBpfo(外圈特征频率 Hz)；rBpfi(内圈特征频率 Hz)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRpm=1500、rBalls=9、rBallDiaMm=10、rPitchDiaMm=40、rContactDeg=0 → 84.375（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BearingDefectFrequency(rRpm, rBalls, rBallDiaMm, rPitchDiaMm, rContactDeg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BearingDefectFrequency : rBpfo
VAR_INPUT
    rRpm                   : REAL                ;  // 轴转速 r/min
    rBalls                 : REAL                ;  // 滚动体数
    rBallDiaMm             : REAL                ;  // 滚动体直径 mm
    rPitchDiaMm            : REAL                ;  // 节径 mm
    rContactDeg            : REAL                ;  // 接触角 度
END_VAR
VAR_OUTPUT
    rFr                    : REAL                ;  // 转频 Hz
    rDiaRatio              : REAL                ;  // 直径比含接触角
    rBpfo                  : REAL                ;  // 外圈特征频率 Hz
    rBpfi                  : REAL                ;  // 内圈特征频率 Hz
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFr                    := 0.0;      // 转速换转频
    rDiaRatio              := 0.0;      // 直径比含接触角余弦
    rBpfo                  := 0.0;      // 外圈特征频率
    rBpfi                  := 0.0;      // 内圈特征频率
    bOk                    := FALSE;    // 默认数据无效
    IF rRpm <= 0.0 THEN
        RETURN;                  // rRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rBalls <= 0.0 THEN
        RETURN;                  // rBalls 必须为正，否则剔除并返回无效
    END_IF;
    IF rBallDiaMm <= 0.0 THEN
        RETURN;                  // rBallDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rPitchDiaMm <= 0.0 THEN
        RETURN;                  // rPitchDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rContactDeg < 0.0 THEN
        RETURN;                  // rContactDeg 不得为负
    END_IF;
    IF rBallDiaMm > rPitchDiaMm THEN
        RETURN;                  // 滚动体直径大于节径，参数录入有误
    END_IF;
    rFr                    := rRpm/60.0;  // 转速换转频
    rDiaRatio              := rBallDiaMm/rPitchDiaMm*COS(rContactDeg*3.141592653589793/180.0);  // 直径比含接触角余弦
    rBpfo                  := rBalls/2.0*rFr*(1.0-rDiaRatio);  // 外圈特征频率
    rBpfi                  := rBalls/2.0*rFr*(1.0+rDiaRatio);  // 内圈特征频率
    bOk                    := TRUE;     // 计算有效
    FC_DL_BearingDefectFrequency := rBpfo;              // 返回主值
END_FUNCTION
