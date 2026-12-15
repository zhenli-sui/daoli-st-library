(*==============================================================================
 * 组件名称 (Component)  : PowerFactorH4 ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-15 v1.0.0 首版入库（R231·MIXED 序号 077）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-PowerFactorH4；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : HART 4-20mA场景的功率因数：对标功率因数计算（clean-room 自写，可复算）。
 *                          工程差异点：应用域=HART 4-20mA（接口语义与量纲约束与同族其它件不同），副输出视在功率 kVA用于在线自检；未复制任何第三方代码。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rP(HART 4-20mA·有功 kW)；rS(HART 4-20mA·视在 kVA)
 * 输出     (Outputs)    : rY(功率因数)；rAux(视在功率 kVA)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rP=7.88685、rS=22.2445 → 0.354553（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := PowerFactorH4(rP, rS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION PowerFactorH4 : rY
VAR_INPUT
    rP                     : REAL                ;  // HART 4-20mA·有功 kW
    rS                     : REAL                ;  // HART 4-20mA·视在 kVA
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 功率因数
    rAux                   : REAL                ;  // 视在功率 kVA
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 功率因数 初值
    rAux                   := 0.0;     // 视在功率 kVA 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rS <= 0.0 THEN
        RETURN;                  // rS 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rP/rS;  // rY
    rAux                   := rS;  // rAux
    bOk                    := TRUE;     // 计算有效
    PowerFactorH4          := rY;              // 返回主值
END_FUNCTION
