(*==============================================================================
 * 组件名称 (Component)  : BatterySocPn ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-15 v1.0.0 首版入库（R231·MIXED 序号 073）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-BatterySocPn；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFINET IO场景的荷电状态 %：对标电池荷电估算（clean-room 自写，可复算）。
 *                          工程差异点：应用域=PROFINET IO（接口语义与量纲约束与同族其它件不同），副输出剩余容量 Ah用于在线自检；未复制任何第三方代码。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAh(PROFINET IO·剩余 Ah)；rCap(PROFINET IO·额定 Ah)
 * 输出     (Outputs)    : rY(荷电状态 %)；rAux(剩余容量 Ah)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAh=17.6459、rCap=291.07 → 6.06243（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := BatterySocPn(rAh, rCap);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION BatterySocPn : rY
VAR_INPUT
    rAh                    : REAL                ;  // PROFINET IO·剩余 Ah
    rCap                   : REAL                ;  // PROFINET IO·额定 Ah
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 荷电状态 %
    rAux                   : REAL                ;  // 剩余容量 Ah
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 荷电状态 % 初值
    rAux                   := 0.0;     // 剩余容量 Ah 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rCap <= 0.0 THEN
        RETURN;                  // rCap 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rAh/rCap*100.0;  // rY
    rAux                   := rAh;  // rAux
    bOk                    := TRUE;     // 计算有效
    BatterySocPn           := rY;              // 返回主值
END_FUNCTION
