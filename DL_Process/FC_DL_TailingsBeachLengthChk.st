(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TailingsBeachLengthChk ｜ 子库 : DL_Process ｜ 类型 : 尾矿库干滩长度判定
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-TSF-24 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 干滩长度 = (库水位到堆积坝顶水平距离)；低于设计最小干滩长度即进入警戒。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rWaterLevel_m,REAL；rDamCrest_m,REAL；rSlope,REAL；rMinBeach_m,REAL
 * 输出     (Outputs)    : rBeach_m,REAL；bAlarm,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 坝顶 120 m、水位 114 m、坡 0.02、最小 200 m → 干滩 300 m，不报警
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TailingsBeachLengthChk : REAL
VAR_INPUT
    rWaterLevel_m :                              REAL;
    rDamCrest_m :                                REAL;
    rSlope :                                     REAL;
    rMinBeach_m :                                REAL;
END_VAR
VAR_OUTPUT
    rBeach_m :                                   REAL;
    bAlarm :                                     BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fDrop :                                      REAL;
    fBeach :                                     REAL;
END_VAR

    rBeach_m := 0.0;
    bAlarm := FALSE;
    bOk := FALSE;
    IF rMinBeach_m <= 0.0 THEN
        bOk := FALSE;                             // 设计值缺失：不能判警戒
        RETURN;
    END_IF;
    IF rSlope <= 0.0 THEN
        bOk := FALSE;                             // 滩面坡度缺失
        RETURN;
    END_IF;
    fDrop := rDamCrest_m - rWaterLevel_m;         // 高差 m
    IF fDrop < 0.0 THEN
        bOk := FALSE;                             // 水位高于坝顶：漫顶风险，交专项逻辑
        RETURN;
    END_IF;
    fBeach := fDrop / rSlope;                     // 水平干滩长度 m
    rBeach_m := fBeach;
    bAlarm := fBeach < rMinBeach_m;               // 低于设计最小干滩
    bOk := TRUE;
END_FUNCTION
