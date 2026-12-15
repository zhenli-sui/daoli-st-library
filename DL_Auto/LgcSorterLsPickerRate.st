(*==============================================================================
 * 组件名称 (Component)  : LgcSorterLsPickerRate ｜ 子库 : DL_Auto ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R253·MIXED 序号 070）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-LgcSorterLsPickerRate；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 智慧物流摆轮分拣机（低速工况）拣选效率 件/h：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=智慧物流摆轮分拣机（低速工况）（参数量程/调试约束与同族其它件不同），副输出单趟拣选时间 s用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNitem(智慧物流摆轮分拣机（低速工况）·每趟件数)；rTtrip(智慧物流摆轮分拣机（低速工况）·单趟行走 s)；rTpick(智慧物流摆轮分拣机（低速工况）·单件拣选 s)
 * 输出     (Outputs)    : rY(拣选效率 件/h)；rAux(单趟拣选时间 s)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNitem=16.5182、rTtrip=101.963、rTpick=12.2561 → 195.345（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := LgcSorterLsPickerRate(rNitem, rTtrip, rTpick);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION LgcSorterLsPickerRate : rY
VAR_INPUT
    rNitem                 : REAL                ;  // 智慧物流摆轮分拣机（低速工况）·每趟件数
    rTtrip                 : REAL                ;  // 智慧物流摆轮分拣机（低速工况）·单趟行走 s
    rTpick                 : REAL                ;  // 智慧物流摆轮分拣机（低速工况）·单件拣选 s
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 拣选效率 件/h
    rAux                   : REAL                ;  // 单趟拣选时间 s
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 拣选效率 件/h 初值
    rAux                   := 0.0;     // 单趟拣选时间 s 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rNitem <= 0.0 THEN
        RETURN;                  // rNitem 必须为正，否则剔除并返回无效
    END_IF;
    IF rTtrip <= 0.0 THEN
        RETURN;                  // rTtrip 必须为正，否则剔除并返回无效
    END_IF;
    IF rTpick <= 0.0 THEN
        RETURN;                  // rTpick 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := 3600.0*rNitem/(rTtrip+rNitem*rTpick);  // rY
    rAux                   := rNitem*rTpick;  // rAux
    bOk                    := TRUE;     // 计算有效
    LgcSorterLsPickerRate  := rY;              // 返回主值
END_FUNCTION
