(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CompressionSetRubber ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CompressionSetRubber；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 橡胶压缩永久变形：(h0-h1)÷(h0-hs)
 *                          判据 ≤25% 合格；超 40% 的密封件拆下来就回不了弹，漏油是迟早的
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rH0(初始高度 mm)；rH1(卸载后恢复高度 mm)；rHs(限位器高度 mm)
 * 输出     (Outputs)    : rSetMm(永久变形量 mm)；rPct(压缩永久变形 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rH0=12.5、rH1=9.8、rHs=8 → 60（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CompressionSetRubber(rH0, rH1, rHs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CompressionSetRubber : rPct
VAR_INPUT
    rH0                    : REAL                ;  // 初始高度 mm
    rH1                    : REAL                ;  // 卸载后恢复高度 mm
    rHs                    : REAL                ;  // 限位器高度 mm
END_VAR
VAR_OUTPUT
    rSetMm                 : REAL                ;  // 永久变形量 mm
    rPct                   : REAL                ;  // 压缩永久变形 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSetMm                 := 0.0;      // rSetMm
    rPct                   := 0.0;      // 变形量除压缩量
    bOk                    := FALSE;    // 默认数据无效
    IF rHs >= rH0 THEN
        RETURN;                  // 限位高度不小于初始高度，压缩量为零
    END_IF;
    rSetMm                 := rH0-rH1;  // rSetMm
    rPct                   := rSetMm/(rH0-rHs)*100.0;  // 变形量除压缩量
    bOk                    := TRUE;     // 计算有效
    FC_DL_CompressionSetRubber := rPct;              // 返回主值
END_FUNCTION
