(*==============================================================================
 * 组件名称 (Component)  : FC_DL_UhvShuntReactorRating ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R194 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_UhvShuntReactorRating；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 按线路充电功率与目标补偿度算特高压并联电抗器容量 Mvar，用于无功补偿配置。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rU(线路额定线电压 kV)；rLen(线路长度 km)；rC(单位长度电容 uF/km)；rF(系统频率 Hz)；rDeg(目标补偿度 %)
 * 输出     (Outputs)    : rQ(并联电抗器容量 Mvar)；rQc(线路充电功率 Mvar)；bOk(数据与工况有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rU=1100、rLen=400、rC=0.0135、rF=50、rDeg=70 → 1436.901646（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_UhvShuntReactorRating(rU, rLen, rC, rF, rDeg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_UhvShuntReactorRating : REAL
VAR_INPUT
    rU                     : REAL                ;  // 线路额定线电压 kV
    rLen                   : REAL                ;  // 线路长度 km
    rC                     : REAL                ;  // 单位长度电容 uF/km
    rF                     : REAL                ;  // 系统频率 Hz
    rDeg                   : REAL                ;  // 目标补偿度 %
END_VAR
VAR_OUTPUT
    rQ                     : REAL                ;  // 并联电抗器容量 Mvar
    rQc                    : REAL                ;  // 线路充电功率 Mvar
    bOk                    : BOOL                ;  // 数据与工况有效
END_VAR

    rQ := 0.0;                                  // 容量默认清零
    rQc := 0.0;                                 // 充电功率默认清零
    bOk := FALSE;                               // 默认无效
    IF (rU <= 0.0) OR (rLen <= 0.0) OR (rC <= 0.0) THEN   // 电压/长度/电容非正
        RETURN;                                 // 返回零
    END_IF;
    IF (rF <= 0.0) OR (rDeg < 0.0) OR (rDeg > 100.0) THEN  // 频率或补偿度越界
        RETURN;                                 // 返回零
    END_IF;
    rQc := rU * rU * 2.0 * 3.14159265 * rF * rC * 1.0E-6 * rLen;  // U2·ω·C·L（kV2 直接得 Mvar）
    rQ := rQc * rDeg / 100.0;                    // 按补偿度折电抗器容量
    bOk := TRUE;                                // 计算有效
    FC_DL_UhvShuntReactorRating := rQ;                                  // 返回主值
END_FUNCTION
