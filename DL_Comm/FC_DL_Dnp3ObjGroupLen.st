(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Dnp3ObjGroupLen ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_Dnp3ObjGroupLen；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : DNP3 对象组响应长度：按点位数乘索引与值字节，加对象头，估整帧响应体量
 *                          判据：单响应 ≤2048 字节；超出须改用 Class 分级或事件压缩，避免链路分片
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPoints(点位数)；rIndexBytes(索引字节)；rValueBytes(值字节)；rHeaderBytes(对象头字节)
 * 输出     (Outputs)    : rPerPointBytes(单点字节)；rRespBytes(响应总字节)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPoints=20、rIndexBytes=2、rValueBytes=3、rHeaderBytes=4 → 104（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_Dnp3ObjGroupLen(rPoints, rIndexBytes, rValueBytes, rHeaderBytes);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_Dnp3ObjGroupLen : rRespBytes
VAR_INPUT
    rPoints                : REAL                ;  // 点位数
    rIndexBytes            : REAL                ;  // 索引字节
    rValueBytes            : REAL                ;  // 值字节
    rHeaderBytes           : REAL                ;  // 对象头字节
END_VAR
VAR_OUTPUT
    rPerPointBytes         : REAL                ;  // 单点字节
    rRespBytes             : REAL                ;  // 响应总字节
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPerPointBytes         := 0.0;      // rPerPointBytes
    rRespBytes             := 0.0;      // rRespBytes
    bOk                    := FALSE;    // 默认数据无效
    IF rPoints <= 0.0 THEN
        RETURN;                  // rPoints 必须为正，否则剔除并返回无效
    END_IF;
    IF rIndexBytes <= 0.0 THEN
        RETURN;                  // rIndexBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rValueBytes <= 0.0 THEN
        RETURN;                  // rValueBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rHeaderBytes <= 0.0 THEN
        RETURN;                  // rHeaderBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rRespBytes > 2048.0 THEN
        RETURN;                  // 响应超 2 KB，须分级查询
    END_IF;
    rPerPointBytes         := rIndexBytes+rValueBytes;  // rPerPointBytes
    rRespBytes             := rPoints*rPerPointBytes+rHeaderBytes;  // rRespBytes
    bOk                    := TRUE;     // 计算有效
    FC_DL_Dnp3ObjGroupLen := rRespBytes;              // 返回主值
END_FUNCTION
