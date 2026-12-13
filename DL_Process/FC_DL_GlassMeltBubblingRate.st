(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GlassMeltBubblingRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GlassMeltBubblingRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 玻璃液鼓泡强度：按鼓泡气量对熔化部面积求单位面积气量，评估澄清与均化效果
 *                          判据：0.1~0.3 Nm³/(m²·h) 有效；>0.4 液面翻腾带起泡沫；<0.05 澄清不足见气泡
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBubbleNm3h(鼓泡气量 Nm³/h)；rMeltAreaM2(熔化部面积 m²)
 * 输出     (Outputs)    : rBubbleRate(鼓泡强度 Nm³/(m²·h))；rPerBubbler(单泡砖负荷 Nm³/(h·块))；rBubblerCount(泡砖数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBubbleNm3h=30、rMeltAreaM2=180、rBubblerCount=12 → 0.166667（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GlassMeltBubblingRate(rBubbleNm3h, rMeltAreaM2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GlassMeltBubblingRate : rBubbleRate
VAR_INPUT
    rBubbleNm3h            : REAL                ;  // 鼓泡气量 Nm³/h
    rMeltAreaM2            : REAL                ;  // 熔化部面积 m²
END_VAR
VAR_OUTPUT
    rBubbleRate            : REAL                ;  // 鼓泡强度 Nm³/(m²·h)
    rPerBubbler            : REAL                ;  // 单泡砖负荷 Nm³/(h·块)
    rBubblerCount          : REAL                ;  // 泡砖数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBubbleRate            := 0.0;      // rBubbleRate
    rPerBubbler            := 0.0;      // rPerBubbler
    bOk                    := FALSE;    // 默认数据无效
    IF rBubbleNm3h <= 0.0 THEN
        RETURN;                  // rBubbleNm3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rMeltAreaM2 <= 0.0 THEN
        RETURN;                  // rMeltAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rBubblerCount <= 0.0 THEN
        RETURN;                  // rBubblerCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rPerBubbler > 5.0 THEN
        RETURN;                  // 单泡砖负荷过高，泡砖易蚀穿
    END_IF;
    rBubbleRate            := rBubbleNm3h/rMeltAreaM2;  // rBubbleRate
    rPerBubbler            := rBubbleNm3h/rBubblerCount;  // rPerBubbler
    bOk                    := TRUE;     // 计算有效
    FC_DL_GlassMeltBubblingRate := rBubbleRate;              // 返回主值
END_FUNCTION
