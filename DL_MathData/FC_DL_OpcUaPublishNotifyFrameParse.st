(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OpcUaPublishNotifyFrameParse
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·OPC UA 二进制（发布通知）
 * 功能 (Function)       : 发布响应（PublishResponse）通知区的字节预算与结构拆分。订阅
 *                         报文是 UA 里最"胖"的一类：一个响应里同时挂订阅号、可用序号
 *                         数组、MoreNotifications 标志与通知消息体。做预分配缓冲时必须
 *                         能算出精确长度，否则要么截断（丢通知）要么每次重分配（抖）。
 *                         本件把长度拆成"固定开销"与"可变部分"两部分输出：固定部分
 *                         含 4 个标量字段，可变部分含可用序号数组（4×n）与通知体
 *                         （由调用方按条累加）。这样上层可以先 allocate 固定部分，
 *                         再按实际条数补齐，避免一次算错全帧重来。
 *                         MoreNotifications 是关键语义：为真表示本响应未发完，对端必须
 *                         立刻再发 Publish 请求，否则队列积压；本件把它单独引出。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 OPC UA Part 4 第 5.13.2 节
 *                         PublishResponse 结构与 Part 6 第 5.2.2 节编码表；
 *                         固定/可变拆分与溢出判定为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数运算。
 * 接口约定 (Contract)   : 数组长度 nx4 字节；通知体长度由调用方给定。
 * 轮次 (Round)          : AUTHOR-R134 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nAvailCnt   : INT  ｜ 可用序号数组元素个数
// [IN   ] nNotifyCnt  : INT  ｜ 通知条目个数
// [IN   ] nNotifyBytes: DINT ｜ 通知体字节合计（各条已编码长度之和）
// [IN   ] bMore       : BOOL ｜ MoreNotifications 标志
// [OUT  ] nFixedBytes : DINT ｜ 固定开销（4+4+1+4+8+4=25）
// [OUT  ] nVarBytes   : DINT ｜ 可变部分（4×nAvail + 通知体）
// [OUT  ] nTotalBytes : DINT ｜ 通知区总字节
// [OUT  ] bOverflow   : BOOL ｜ 通知条数超上限（须分次发送）
// [OUT  ] bNeedRepublish: BOOL｜ More 标志为真，须立即续发 Publish
// [OUT  ] bBad        : BOOL ｜ 入参非法
// [RET  ] 通知区字节  : DINT ｜ 非法时返回 -1
// 计算口径 / formula: 固定=订阅号4+数组计数4+More1+序号4+时间8+条数4=25；可变=4n+通知体
// 调用示例 / usage:
//   nB := FC_DL_OpcUaPublishNotifyFrameParse(nAvailCnt := 4, nNotifyCnt := 12,
//           nNotifyBytes := 132, bMore := FALSE, nFixedBytes => nFx,
//           nVarBytes => nVr, nTotalBytes => nTot, bOverflow => bOv, bBad => bB);
// 扫描周期 / 事件触发（每次组发布响应或解析响应时调用）
// 运行环境 / env:   IEC 61131-3 标准 ST；不含 ResponseHeader（由上层另行计入）
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_OpcUaPublishNotifyFrameParse : DINT
VAR_INPUT
    nAvailCnt    : INT;    // 可用序号个数 [-] / Available sequence numbers
    nNotifyCnt   : INT;    // 通知条数 [-] / Notification count
    nNotifyBytes : DINT;   // 通知体字节 [byte] / Notification body bytes
    bMore        : BOOL;   // 未完标志 [-] / More notifications flag
END_VAR
VAR_OUTPUT
    nFixedBytes : DINT;   // 固定开销 [byte] / Fixed overhead
    nVarBytes   : DINT;   // 可变部分 [byte] / Variable part
    nTotalBytes : DINT;   // 总字节 [byte] / Total bytes
    bOverflow   : BOOL;   // 溢出 / Overflow
    bNeedRepublish : BOOL;   // 需立即续发 Publish / Need immediate republish
    bBad        : BOOL;   // 入参非法 / Bad input
END_VAR
VAR CONSTANT
    DL_FIXED    : DINT := 25;     // 4+4+1+4+8+4 [byte] / Fixed overhead
    DL_MAX_AVAIL: INT := 1024;    // 可用序号上限 [个] / Sequence array ceiling
    DL_MAX_NTF  : INT := 4096;    // 通知条数上限 [条] / Notification ceiling
    DL_MAX_BODY : DINT := 16777216; // 体上限 [byte] / Body ceiling
END_VAR

// 段 1｜预置
FC_DL_OpcUaPublishNotifyFrameParse := -1;
nFixedBytes := 0;
nVarBytes := 0;
nTotalBytes := 0;
bOverflow := FALSE;
bNeedRepublish := FALSE;
bBad := FALSE;

// 段 2｜域闸：两个计数不得为负或越上限
IF (nAvailCnt < 0) OR (nNotifyCnt < 0) OR (nNotifyBytes < 0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF nAvailCnt > DL_MAX_AVAIL THEN
    bOverflow := TRUE;   // 可用序号过多，须分次确认后再发
    nAvailCnt := DL_MAX_AVAIL;
END_IF;
IF nNotifyCnt > DL_MAX_NTF THEN
    bOverflow := TRUE;   // 通知过多，应拆多个响应靠 More 标志续发
    nNotifyCnt := DL_MAX_NTF;
END_IF;
IF nNotifyBytes > DL_MAX_BODY THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜长度拆分（bMore 不占额外字节，它已含在固定开销的 1 字节里）
bNeedRepublish := bMore;   // 为真则上层必须立刻再发 Publish，否则队列积压
nFixedBytes := DL_FIXED;
nVarBytes := 4 * INT_TO_DINT(nAvailCnt) + nNotifyBytes;
nTotalBytes := nFixedBytes + nVarBytes;

FC_DL_OpcUaPublishNotifyFrameParse := nTotalBytes;
END_FUNCTION
