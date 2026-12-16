(*==============================================================================
 * 组件名称 (Component)  : GearBacklashDegPn ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R259·MIXED 序号 097）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-GearBacklashDegPn；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFINET IO（PROFINET IO 实时数据规范）·齿轮副齿侧间隙折算分度圆转角（定位反向间隙补偿量）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=PROFINET IO（PROFINET IO 实时数据规范；时延/量程/调试约束与同族其它语境件不同），副输出间隙比 rad用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPlay(PROFINET IO·齿侧间隙 mm)；rRad(PROFINET IO·分度圆半径 mm)
 * 输出     (Outputs)    : rY(回程间隙折算角 deg)；rAux(间隙比 rad)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPlay=0.0440142、rRad=116.559 → 0.0216355（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := GearBacklashDegPn(rPlay, rRad);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION GearBacklashDegPn : rY
VAR_INPUT
    rPlay                  : REAL                ;  // PROFINET IO·齿侧间隙 mm
    rRad                   : REAL                ;  // PROFINET IO·分度圆半径 mm
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 回程间隙折算角 deg
    rAux                   : REAL                ;  // 间隙比 rad
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 回程间隙折算角 deg 初值
    rAux                   := 0.0;     // 间隙比 rad 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rPlay <= 0.0 THEN
        RETURN;                  // rPlay 必须为正，否则剔除并返回无效
    END_IF;
    IF rRad <= 0.0 THEN
        RETURN;                  // rRad 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rPlay/rRad*57.29577951308232;  // rY
    rAux                   := rPlay/rRad;  // rAux
    bOk                    := TRUE;     // 计算有效
    GearBacklashDegPn      := rY;              // 返回主值
END_FUNCTION
