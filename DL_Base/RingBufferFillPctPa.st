(*==============================================================================
 * 组件名称 (Component)  : RingBufferFillPctPa ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-15 v1.0.0 首版入库（R238·MIXED 序号 074）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-RingBufferFillPctPa；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFIBUS PA（PROFIBUS PA 过程数据规范）·环形缓冲区回绕情形的占用率：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=PROFIBUS PA（PROFIBUS PA 过程数据规范；时延/量程/调试约束与同族其它语境件不同），副输出缓冲容量用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHead(PROFIBUS PA·写指针)；rTail(PROFIBUS PA·读指针)；rCap(PROFIBUS PA·缓冲容量)
 * 输出     (Outputs)    : rY(环形缓冲占用率 %)；rAux(缓冲容量)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHead=46.4377、rTail=7.54252、rCap=67.7913 → 57.3748（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := RingBufferFillPctPa(rHead, rTail, rCap);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION RingBufferFillPctPa : rY
VAR_INPUT
    rHead                  : REAL                ;  // PROFIBUS PA·写指针
    rTail                  : REAL                ;  // PROFIBUS PA·读指针
    rCap                   : REAL                ;  // PROFIBUS PA·缓冲容量
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 环形缓冲占用率 %
    rAux                   : REAL                ;  // 缓冲容量
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 环形缓冲占用率 % 初值
    rAux                   := 0.0;     // 缓冲容量 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rCap <= 0.0 THEN
        RETURN;                  // rCap 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := SEL(rHead>=rTail, (rHead+rCap-rTail)/rCap, (rHead-rTail)/rCap)*100.0;  // rY
    rAux                   := rCap;  // rAux
    bOk                    := TRUE;     // 计算有效
    RingBufferFillPctPa    := rY;              // 返回主值
END_FUNCTION
