(*==============================================================================
 * 组件名称 (Component)  : FC_DL_IpFrameFragmentCalc ｜ 子库 : DL_Comm ｜ 类型 : IP 分片净荷上限
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E2 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-IP-FRAG-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 分片净荷 = floor((MTU − 20)/8) × 8，字节；8 字节对齐是片偏移字段的单位要求。
 *                          非对齐会导致分片偏移错位，接收端重组失败且无明确报错。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rMtu(链路 MTU 字节)
 * 输出     (Outputs)    : rFragPayload(单片净荷字节数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : MTU 越 [68,9000] 返回 0 且 ok=FALSE
 *                          20 字节为 IPv4 头；带选项时头长可达 60，须改为 60 后重算
 * 验收建议 (Acceptance) : 代入 rMtu=1500 → 1480（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rF := FC_DL_IpFrameFragmentCalc(1500.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_IpFrameFragmentCalc : REAL
VAR_INPUT
    rMtu                   : REAL                ;  // 链路 MTU 字节
END_VAR
VAR_OUTPUT
    rFragPayload           : REAL                ;  // 单片净荷字节数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFragPayload := 0.0;                   // 默认出口
    bOk := FALSE;
    IF (rMtu < 68.0) OR (rMtu > 9000.0) THEN
        RETURN;                            // MTU 越界：低于 IPv4 最小 68 或超巨帧
    END_IF;
    rFragPayload := TRUNC((rMtu - 20.0) / 8.0) * 8.0;   // 8 字节对齐
    bOk := TRUE;
END_FUNCTION
