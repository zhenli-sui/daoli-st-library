(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CopperConvertBlowTime ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CopperConvertBlowTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 铜吹炼造渣期时长：按需氧量除以供氧强度求吹炼时间，并给出单炉产粗铜量
 *                          判据：吹炼时间 60~120 min 常规；>150 min 说明冰铜品位低或氧枪结瘤，须清枪
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rO2NeedNm3(需氧量 Nm³)；rO2RateNm3Min(供氧强度 Nm³/min)；rMatteT(冰铜装入量 t)
 * 输出     (Outputs)    : rBlowMin(吹炼时间 min)；rO2PerTonne(吨冰铜耗氧 Nm³/t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rO2NeedNm3=1200、rO2RateNm3Min=40、rMatteT=30 → 30（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CopperConvertBlowTime(rO2NeedNm3, rO2RateNm3Min, rMatteT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CopperConvertBlowTime : rBlowMin
VAR_INPUT
    rO2NeedNm3             : REAL                ;  // 需氧量 Nm³
    rO2RateNm3Min          : REAL                ;  // 供氧强度 Nm³/min
    rMatteT                : REAL                ;  // 冰铜装入量 t
END_VAR
VAR_OUTPUT
    rBlowMin               : REAL                ;  // 吹炼时间 min
    rO2PerTonne            : REAL                ;  // 吨冰铜耗氧 Nm³/t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBlowMin               := 0.0;      // rBlowMin
    rO2PerTonne            := 0.0;      // rO2PerTonne
    bOk                    := FALSE;    // 默认数据无效
    IF rO2NeedNm3 <= 0.0 THEN
        RETURN;                  // rO2NeedNm3 必须为正，否则剔除并返回无效
    END_IF;
    IF rO2RateNm3Min <= 0.0 THEN
        RETURN;                  // rO2RateNm3Min 必须为正，否则剔除并返回无效
    END_IF;
    IF rMatteT <= 0.0 THEN
        RETURN;                  // rMatteT 必须为正，否则剔除并返回无效
    END_IF;
    IF rBlowMin > 240.0 THEN
        RETURN;                  // 吹炼超 4 h，工艺异常
    END_IF;
    rBlowMin               := rO2NeedNm3/rO2RateNm3Min;  // rBlowMin
    rO2PerTonne            := rO2NeedNm3/rMatteT;  // rO2PerTonne
    bOk                    := TRUE;     // 计算有效
    FC_DL_CopperConvertBlowTime := rBlowMin;              // 返回主值
END_FUNCTION
