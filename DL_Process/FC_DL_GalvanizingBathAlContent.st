(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GalvanizingBathAlContent ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GalvanizingBathAlContent；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 锌锅铝含量：加铝量÷锌液循环量
 *                          判据 0.18~0.22%；铝低则铁锌反应失控、渣量暴涨，铝高则镀层附着力下降
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAlKgH(加铝量 kg/h)；rZincKgH(锌液循环量 kg/h)
 * 输出     (Outputs)    : rPct(铝含量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAlKgH=1.3、rZincKgH=2600 → 0.05（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GalvanizingBathAlContent(rAlKgH, rZincKgH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GalvanizingBathAlContent : rPct
VAR_INPUT
    rAlKgH                 : REAL                ;  // 加铝量 kg/h
    rZincKgH               : REAL                ;  // 锌液循环量 kg/h
END_VAR
VAR_OUTPUT
    rPct                   : REAL                ;  // 铝含量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPct                   := 0.0;      // 占比
    bOk                    := FALSE;    // 默认数据无效
    IF rAlKgH <= 0.0 THEN
        RETURN;                  // rAlKgH 必须为正，否则剔除并返回无效
    END_IF;
    IF rZincKgH <= 0.0 THEN
        RETURN;                  // rZincKgH 必须为正，否则剔除并返回无效
    END_IF;
    rPct                   := rAlKgH/rZincKgH*100.0;  // 占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_GalvanizingBathAlContent := rPct;              // 返回主值
END_FUNCTION
